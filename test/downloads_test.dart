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
import 'package:kgmusic/core/downloads/download_playlist.dart';
import 'package:kgmusic/core/downloads/download_store.dart';
import 'package:kgmusic/core/downloads/download_transfer.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';

const foo = Song(
  id: 'foo',
  title: '测试音频',
  hashes: AudioHashes(standard: 'foo-standard', high: 'foo-high'),
);
const bar = Song(
  id: 'bar',
  title: '另一歌曲',
  hashes: AudioHashes(standard: 'bar-standard'),
);

void main() {
  late Directory directory;
  late HttpServer server;
  late Uri uri;
  late Uint8List audio;
  const transfer = DownloadTransfer(allowLoopback: true);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kg-download-test-');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    uri = Uri.parse('http://127.0.0.1:${server.port}/recording');
    audio = _wav(16000);
  });

  tearDown(() async {
    await server.close(force: true);
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test(
    'strong validator appends only the exact remaining byte range',
    () async {
      final part = File('${directory.path}/song.part');
      const split = 821;
      await part.writeAsBytes(audio.sublist(0, split));
      server.listen((request) {
        expect(request.headers.value('range'), 'bytes=$split-');
        expect(request.headers.value('if-range'), '"v1"');
        request.response
          ..statusCode = HttpStatus.partialContent
          ..headers.set('etag', '"v1"')
          ..headers.set(
            'content-range',
            'bytes $split-${audio.length - 1}/${audio.length}',
          )
          ..contentLength = audio.length - split
          ..add(audio.sublist(split));
        unawaited(request.response.close());
      });
      final result = await transfer.receive(
        uri: uri,
        part: part,
        control: DownloadControl(),
        previous: (
          bytes: split,
          total: audio.length,
          etag: '"v1"',
          identity: DownloadTransfer.resourceIdentity(uri),
        ),
        progress: (_) async {},
      );
      expect(await part.readAsBytes(), audio);
      expect(result.extension, 'wav');
      expect(result.digest, sha256.convert(audio).toString());
    },
  );

  test(
    'stale range or 416 never promotes a partial or appends another file',
    () async {
      final part = File('${directory.path}/song.part');
      await part.writeAsBytes(List.filled(713, 42));
      final requests = <String?>[];
      server.listen((request) {
        requests.add(request.headers.value('range'));
        if (requests.length == 1) {
          request.response
            ..statusCode = HttpStatus.requestedRangeNotSatisfiable
            ..headers.set('content-range', 'bytes */${audio.length}');
        } else {
          request.response
            ..headers.set('etag', '"new"')
            ..contentLength = audio.length
            ..add(audio);
        }
        unawaited(request.response.close());
      });
      await transfer.receive(
        uri: uri,
        part: part,
        control: DownloadControl(),
        previous: (
          bytes: 713,
          total: audio.length,
          etag: '"old"',
          identity: DownloadTransfer.resourceIdentity(uri),
        ),
        progress: (_) async {},
      );
      expect(requests, ['bytes=713-', null]);
      expect(await part.readAsBytes(), audio);
    },
  );

  test('unencrypted audio is required before promotion', () async {
    server.listen((request) async {
      request.response.write('<html>only a provider error</html>');
      await request.response.close();
    });
    await expectLater(
      transfer.receive(
        uri: uri,
        part: File('${directory.path}/song.part'),
        control: DownloadControl(),
        previous: null,
        progress: (_) async {},
      ),
      throwsA(
        isA<DownloadFailure>().having(
          (e) => e.problem,
          'problem',
          DownloadProblem.unsupportedFormat,
        ),
      ),
    );
  });

  test(
    'whole playlist walks every page and rejects ambiguous partial totals',
    () async {
      final pages = <int>[];
      final full = await collectDownloadPlaylist((page, size) async {
        pages.add(page);
        return SearchPage(
          songs: page == 1
              ? [foo, bar]
              : [const Song(id: 'third', title: '第三首', hashes: AudioHashes())],
          page: page,
          pageSize: size,
          total: 3,
        );
      }, pageSize: 2);
      expect(pages, [1, 2]);
      expect(full.map((song) => song.id), ['foo', 'bar', 'third']);
      await expectLater(
        collectDownloadPlaylist(
          (page, size) async => SearchPage(
            songs: [foo, bar],
            page: page,
            pageSize: size,
            total: 6,
          ),
          pageSize: 2,
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'queue shares batch items, refreshes expired playable URL and plays exact file after restart',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final store = DownloadStore(db);
      final session = AccountSession()..update(_account(1));
      var calls = 0;
      var expired = true;
      server.listen((request) async {
        calls++;
        if (expired) {
          expired = false;
          request.response.statusCode = HttpStatus.forbidden;
        } else {
          request.response
            ..contentLength = audio.length
            ..add(audio);
        }
        await request.response.close();
      });
      final sdk = _Resolver(
        (song, _) async => PlayableResolution(
          url: uri.replace(queryParameters: {'temporary': '$calls'}).toString(),
          quality: AudioQuality.standard,
        ),
      );
      DownloadManager make() => DownloadManager(
        store: store,
        sdk: sdk,
        session: session,
        directory: () async => directory,
        transfer: transfer,
      );
      var manager = make();
      addTearDown(() async {
        await manager.dispose();
        await session.dispose();
        await db.close();
      });
      await manager.setNetworkAllowed(false);
      final a = await manager.enqueue(
        '整单',
        [foo, foo],
        quality: AudioQuality.standard,
        allowLower: false,
      );
      final b = await manager.enqueue(
        '多选',
        [foo],
        quality: AudioQuality.standard,
        allowLower: false,
      );
      var view = await store.view(1);
      expect(view.groups.length, 2);
      expect(view.jobs, hasLength(1));
      await manager.cancelGroup(a);
      expect(await store.groupJobs(1, b), [view.jobs.single.id]);
      await manager.setNetworkAllowed(true);
      final ready = await _waitForDownloads(
        store,
        1,
        (view) => view.jobs.single.status == DownloadState.ready,
      );
      expect(calls, 2);
      final row = ready.jobs.single;
      expect(row.entityTag, isNull);
      expect(row.sourceIdentity, isNull);
      expect(row.digest, 'audio-v1:${sha256.convert(audio)}');
      expect((await store.jobs(2)), isEmpty);
      await manager.dispose();
      await server.close(force: true);
      manager = make();
      await manager.syncSession();
      var local = await manager.localSource(
        foo,
        quality: AudioQuality.standard,
      );
      expect(await local?.file.readAsBytes(), audio);
      session.update(_account(2));
      await manager.syncSession();
      expect(await manager.localSource(foo), isNull);
      session.update(_account(1));
      await manager.syncSession();
      final retained = local!.file;
      await manager.remove(row.id);
      expect(await retained.exists(), isTrue);
      local.release();
      await _waitForDownloads(
        store,
        1,
        (view) => view.jobs.every((job) => job.id != row.id),
      );
      expect(await retained.exists(), isFalse);
    },
  );

  test(
    'strict quality rejects fallback, explicit fallback saves its actual quality; previews never fetch',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final store = DownloadStore(db);
      final session = AccountSession()..update(_account(9));
      var requests = 0;
      server.listen((request) async {
        requests++;
        request.response
          ..contentLength = audio.length
          ..add(audio);
        await request.response.close();
      });
      final manager = DownloadManager(
        store: store,
        session: session,
        directory: () async => directory,
        transfer: transfer,
        sdk: _Resolver(
          (song, requested) async => song.id == bar.id
              ? PreviewResolution(
                  url: uri.toString(),
                  quality: AudioQuality.standard,
                )
              : PlayableResolution(
                  url: uri.toString(),
                  quality: AudioQuality.standard,
                ),
        ),
      );
      addTearDown(() async {
        await manager.dispose();
        await session.dispose();
        await db.close();
      });
      await manager.enqueue(
        '原音质',
        [foo],
        quality: AudioQuality.high,
        allowLower: false,
      );
      await manager.enqueue(
        '可降低',
        [foo, bar],
        quality: AudioQuality.high,
        allowLower: true,
      );
      final settled = await _waitForDownloads(
        store,
        9,
        (view) =>
            view.jobs.length == 3 &&
            view.jobs.every(
              (row) =>
                  row.status == DownloadState.ready ||
                  row.status == DownloadState.failed,
            ),
      );
      final rows = settled.jobs;
      expect(rows[0].failure, DownloadProblem.qualityUnavailable);
      expect(rows[1].quality, AudioQuality.standard);
      expect(rows[2].failure, DownloadProblem.unavailable);
      expect(requests, 1);
    },
  );

  test(
    'pause aborts a live stream and resumes it under the same validator',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final store = DownloadStore(db);
      final session = AccountSession()..update(_account(1));
      final media = _wav(450000);
      const split = 620000;
      final held = Completer<void>();
      final requests = <String?>[];
      server.listen((request) async {
        final range = request.headers.value('range');
        requests.add(range);
        final response = request.response..headers.set('etag', '"stable"');
        if (range == null) {
          response
            ..contentLength = media.length
            ..add(media.sublist(0, split));
          try {
            await response.flush();
            await held.future;
          } catch (_) {
            // Closing the client socket is the expected pause path.
          }
        } else {
          final from = int.parse(range.substring(6, range.length - 1));
          response
            ..statusCode = HttpStatus.partialContent
            ..headers.set(
              'content-range',
              'bytes $from-${media.length - 1}/${media.length}',
            )
            ..contentLength = media.length - from
            ..add(media.sublist(from));
        }
        try {
          await response.close();
        } catch (_) {}
      });
      final manager = DownloadManager(
        store: store,
        session: session,
        directory: () async => directory,
        transfer: transfer,
        sdk: _Resolver(
          (_, _) async => PlayableResolution(
            url: uri.toString(),
            quality: AudioQuality.standard,
          ),
        ),
      );
      addTearDown(() async {
        if (!held.isCompleted) held.complete();
        await manager.dispose();
        await session.dispose();
        await db.close();
      });
      await manager.enqueue(
        '持续下载',
        [foo],
        quality: AudioQuality.standard,
        allowLower: false,
      );
      final started = await _waitForDownloads(
        store,
        1,
        (view) => view.jobs.single.receivedBytes >= 512 * 1024,
      );
      final row = started.jobs.single;
      final idle = manager.activity.firstWhere((busy) => !busy);
      await manager.pause(row.id);
      // The HTTP response is still held open: this idle notification proves
      // that the cancelled worker has stopped and closed its partial file.
      await idle.timeout(const Duration(seconds: 5));
      final checkpoint = (await store.jobs(1)).single;
      expect(checkpoint.status, DownloadState.paused);
      expect(checkpoint.receivedBytes, greaterThanOrEqualTo(row.receivedBytes));
      final part = File('${directory.path}/1/${row.id}.part');
      final written = await part.length();
      expect(written, inInclusiveRange(checkpoint.receivedBytes, split));

      // Deliberately simulate additional uncheckpointed bytes independent
      // of how the kernel delivered its last chunk. Resume must discard them.
      await part.writeAsBytes(List.filled(8192, 0xA5), mode: FileMode.append);
      expect(await part.length(), greaterThan(checkpoint.receivedBytes));
      await manager.resume(row.id);
      await _waitForDownloads(
        store,
        1,
        (view) => view.jobs.single.status == DownloadState.ready,
      );
      expect(requests, [null, 'bytes=${checkpoint.receivedBytes}-']);
      expect(await (await manager.localSource(foo))?.file.readAsBytes(), media);
    },
  );

  test('a storage failure never marks a partial as available', () async {
    final blocker = File('${directory.path}/not-a-directory');
    await blocker.writeAsString('occupied');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final store = DownloadStore(db);
    final session = AccountSession()..update(_account(3));
    final manager = DownloadManager(
      store: store,
      session: session,
      directory: () async => Directory(blocker.path),
      transfer: transfer,
      sdk: _Resolver(
        (_, _) async => PlayableResolution(
          url: uri.toString(),
          quality: AudioQuality.standard,
        ),
      ),
    );
    addTearDown(() async {
      await manager.dispose();
      await session.dispose();
      await db.close();
    });
    await manager.enqueue(
      '空间不足',
      [foo],
      quality: AudioQuality.standard,
      allowLower: false,
    );
    final failed = await _waitForDownloads(
      store,
      3,
      (view) => view.jobs.single.status == DownloadState.failed,
    );
    expect(failed.jobs.single.failure, DownloadProblem.storage);
    expect(await manager.localSource(foo), isNull);
  });

  test(
    'a valid published file is recovered after the SQL commit is interrupted',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final store = DownloadStore(db);
      final session = AccountSession()..update(_account(2));
      final manager = DownloadManager(
        store: store,
        session: session,
        directory: () async => directory,
        sdk: _Resolver((_, _) async => throw TestFailure('no network')),
      );
      addTearDown(() async {
        await manager.dispose();
        await session.dispose();
        await db.close();
      });
      await store.enqueue(
        2,
        '重启',
        [foo],
        AudioQuality.standard,
        allowLower: false,
      );
      final job = (await store.jobs(2)).single;
      final target = File('${directory.path}/2/${job.id}.wav');
      await target.parent.create();
      await target.writeAsBytes(audio, flush: true);
      await store.updateJob(
        2,
        job.id,
        AudioDownloadsCompanion(
          state: Value(DownloadState.publishing.name),
          actualQuality: Value(AudioQuality.standard.name),
          extensionName: const Value('wav'),
          totalBytes: Value(audio.length),
          digest: Value(sha256.convert(audio).toString()),
        ),
      );
      await manager.syncSession();
      expect((await store.jobs(2)).single.status, DownloadState.ready);
      expect(
        await (await manager.localSource(foo))?.file.length(),
        audio.length,
      );
    },
  );
}

class _Resolver implements PlayerSdk {
  const _Resolver(this.result);
  final Future<PlaybackResolution> Function(Song song, AudioQuality requested)
  result;

  @override
  Future<PlaybackResolution> resolve(
    Song song, {
    AudioQuality quality = AudioQuality.standard,
    bool freePreview = false,
  }) => result(song, quality);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AuthSnapshot _account(int id) =>
    AuthSnapshot(authenticated: true, fingerprintRegistered: true, userId: id);

Future<DownloadView> _waitForDownloads(
  DownloadStore store,
  int owner,
  bool Function(DownloadView) predicate,
) => store
    .watch(owner)
    .timeout(const Duration(seconds: 5))
    .firstWhere(predicate);

Uint8List _wav(int samples) {
  final bytes = Uint8List(44 + 2 * samples);
  final header = ByteData.sublistView(bytes);
  void label(int offset, String text) =>
      bytes.setRange(offset, offset + 4, text.codeUnits);
  label(0, 'RIFF');
  header.setUint32(4, bytes.length - 8, Endian.little);
  label(8, 'WAVE');
  label(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 8000, Endian.little);
  header.setUint32(28, 16000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  label(36, 'data');
  header.setUint32(40, samples * 2, Endian.little);
  for (var index = 0; index < samples; index++) {
    header.setInt16(
      44 + index * 2,
      index % 40 < 20 ? 1000 : -1000,
      Endian.little,
    );
  }
  return bytes;
}
