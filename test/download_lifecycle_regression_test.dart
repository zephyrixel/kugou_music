import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/downloads/download_store.dart';
import 'package:kgmusic/core/downloads/download_transfer.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';

const _song = Song(
  id: 'fixture',
  title: '合成音频',
  hashes: AudioHashes(standard: 'standard-hash', high: 'high-hash'),
);
const _standard = AudioQuality.standard;
AuthSnapshot _account(int id) =>
    AuthSnapshot(authenticated: true, fingerprintRegistered: true, userId: id);

void main() {
  late AppDatabase db;
  late DownloadStore store;
  late AccountSession session;
  late Directory dir;
  late DownloadManager manager;
  late _Sdk sdk;
  Completer<Directory>? directoryGate;
  Completer<void>? directoryEntered;

  setUp(() async {
    directoryGate = null;
    directoryEntered = null;
    dir = await Directory.systemTemp.createTemp('kg-lifecycle-');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = DownloadStore(db);
    session = AccountSession()..update(_account(1));
    sdk = _Sdk();
    manager = DownloadManager(
      store: store,
      sdk: sdk,
      session: session,
      directory: () async {
        final gate = directoryGate;
        if (gate == null) return dir;
        final entered = directoryEntered;
        if (entered != null && !entered.isCompleted) entered.complete();
        return gate.future;
      },
      transfer: const DownloadTransfer(allowLoopback: true),
    );
  });

  tearDown(() async {
    if (directoryGate case final gate? when !gate.isCompleted) {
      gate.complete(dir);
    }
    await manager.dispose();
    await session.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<(AudioDownload, File)> seed(
    int owner,
    DownloadState state,
    Uint8List bytes,
  ) async {
    final group = await store.enqueue(
      owner,
      '本地文件',
      [_song],
      _standard,
      allowLower: false,
    );
    final id = (await store.groupJobs(owner, group)).single;
    final file = File('${dir.path}/$owner/$id.wav');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    await store.updateJob(
      owner,
      id,
      AudioDownloadsCompanion(
        state: Value(state.name),
        actualQuality: Value(_standard.name),
        extensionName: const Value('wav'),
        totalBytes: Value(bytes.length),
        digest: Value(sha256.convert(bytes).toString()),
      ),
    );
    return ((await store.job(owner, id))!, file);
  }

  Future<HttpServer> serveAudio() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    sdk.uri = Uri.parse('http://127.0.0.1:${server.port}/synthetic.wav');
    return server;
  }

  test('a playback lease does not consume a newer download request', () async {
    await manager.setNetworkAllowed(false);
    final (row, file) = await seed(1, DownloadState.ready, _wav());
    await manager.syncSession();
    final source = await manager.localSource(_song);
    expect(source, isNotNull);
    await manager.remove(row.id);
    expect(await file.exists(), isTrue);
    final group = await manager.enqueue(
      '再次下载',
      [_song],
      quality: _standard,
      allowLower: false,
    );
    final requested = (await store.groupJobs(1, group)).single;
    expect(requested, isNot(row.id));
    expect((await store.job(1, requested))?.status, DownloadState.queued);
    source!.release();
    await store
        .watch(1)
        .firstWhere((view) => view.jobs.every((job) => job.id != row.id))
        .timeout(const Duration(seconds: 5));
    expect(await file.exists(), isFalse);
    expect(await store.groupJobs(1, group), [requested]);
  });

  test(
    'switching accounts during publication starts the new queue independently',
    () async {
      final (old, _) = await seed(1, DownloadState.publishing, _wav());
      await store.enqueue(2, '另一账号', [_song], _standard, allowLower: false);
      final server = await serveAudio();
      server.listen(_serve);
      final watch = store
          .watch(2)
          .firstWhere((view) => view.jobs.single.status == DownloadState.ready);
      final gate = Completer<Directory>();
      final entered = Completer<void>();
      directoryGate = gate;
      directoryEntered = entered;
      final oldRecovery = manager.syncSession();
      await entered.future.timeout(const Duration(seconds: 5));
      session.update(_account(2));
      final newRecovery = manager.syncSession();
      gate.complete(dir);
      await Future.wait([oldRecovery, newRecovery]);
      await watch.timeout(const Duration(seconds: 5));
      expect(sdk.calls, 1);
      expect((await store.job(1, old.id))?.status, DownloadState.publishing);
    },
  );

  test('unverified legacy ready files cannot be opened as audio', () async {
    final valid = _wav();
    final truncated = Uint8List.sublistView(valid, 0, 32);
    final (row, _) = await seed(1, DownloadState.ready, truncated);
    expect(await manager.localSource(_song), isNull);
    expect((await store.job(1, row.id))?.status, DownloadState.failed);
  });

  test('shared rows can be removed only from the current batch', () async {
    await manager.setNetworkAllowed(false);
    final a = await manager.enqueue(
      '甲',
      [_song],
      quality: _standard,
      allowLower: false,
    );
    final b = await manager.enqueue(
      '乙',
      [_song],
      quality: _standard,
      allowLower: false,
    );
    final id = (await store.groupJobs(1, a)).single;
    expect(await store.groupJobs(1, b), [id]);
    await manager.setGroupPaused(a, true);
    await manager.removeFromGroup(a, id);
    expect(await store.groupJobs(1, a), isEmpty);
    expect(await store.groupJobs(1, b), [id]);
    expect(await store.activeMembership(1, id), isTrue);
    await manager.removeFromGroup(b, id);
    expect(await store.job(1, id), isNull);
  });

  test(
    'equivalent standard preferences and authorized fallback share one copy',
    () async {
      final server = await serveAudio();
      var requests = 0;
      server.listen((request) async {
        requests++;
        await _serve(request);
      });
      await manager.setNetworkAllowed(false);
      final a = await manager.enqueue(
        '甲',
        [_song],
        quality: _standard,
        allowLower: false,
      );
      final b = await manager.enqueue(
        '乙',
        [_song],
        quality: _standard,
        allowLower: true,
      );
      final c = await manager.enqueue(
        '允许降级',
        [_song],
        quality: AudioQuality.high,
        allowLower: true,
      );
      final d = await manager.enqueue(
        '严格高音质',
        [_song],
        quality: AudioQuality.high,
        allowLower: false,
      );
      expect(await store.groupJobs(1, a), await store.groupJobs(1, b));
      final settle = store
          .watch(1)
          .firstWhere(
            (view) =>
                view.jobs.length == 2 &&
                view.jobs.any((row) => row.status == DownloadState.ready) &&
                view.jobs.any(
                  (row) => row.failure == DownloadProblem.qualityUnavailable,
                ),
          );
      await manager.setNetworkAllowed(true);
      await settle.timeout(const Duration(seconds: 5));
      expect(requests, 1);
      expect(await store.groupJobs(1, a), await store.groupJobs(1, c));
      expect(await store.groupJobs(1, a), isNot(await store.groupJobs(1, d)));
      expect(sdk.calls, 3);
    },
  );
}

class _Sdk implements PlayerSdk {
  Uri? uri;
  int calls = 0;

  @override
  Future<PlaybackResolution> resolve(
    Song song, {
    AudioQuality quality = _standard,
    bool freePreview = false,
  }) async {
    calls++;
    return PlayableResolution(url: uri!.toString(), quality: _standard);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _serve(HttpRequest request) async {
  final bytes = _wav();
  request.response
    ..contentLength = bytes.length
    ..add(bytes);
  await request.response.close();
}

Uint8List _wav() {
  final bytes = Uint8List(44 + 16000);
  final data = ByteData.sublistView(bytes);
  void label(int offset, String word) =>
      bytes.setRange(offset, offset + 4, word.codeUnits);
  void write32(int offset, int value) =>
      data.setUint32(offset, value, Endian.little);
  void write16(int offset, int value) =>
      data.setUint16(offset, value, Endian.little);
  label(0, 'RIFF');
  write32(4, bytes.length - 8);
  label(8, 'WAVE');
  label(12, 'fmt ');
  write32(16, 16);
  write16(20, 1);
  write16(22, 1);
  write32(24, 8000);
  write32(28, 16000);
  write16(32, 2);
  write16(34, 16);
  label(36, 'data');
  write32(40, 16000);
  return bytes;
}
