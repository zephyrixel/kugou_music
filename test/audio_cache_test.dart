// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';

void main() {
  const song = Song(
    id: 'mix:42',
    title: 'Cache Song',
    hashes: AudioHashes(standard: 'standard-hash', high: 'high-hash'),
  );

  test('audio cache identity ignores signed URL query parameters', () async {
    final directory = await Directory.systemTemp.createTemp('kgmusic-audio-');
    addTearDown(() => directory.delete(recursive: true));
    final manager = await AudioCacheManager.create(directory: directory);
    addTearDown(manager.dispose);

    final first = await manager.sourceFor(
      song,
      const PlayableResolution(
        url: 'https://example.com/audio/song.mp3?token=first',
        quality: AudioQuality.standard,
      ),
    );
    final second = await manager.sourceFor(
      song,
      const PlayableResolution(
        url: 'https://example.com/audio/song.mp3?token=second',
        quality: AudioQuality.standard,
      ),
    );
    final high = await manager.sourceFor(
      song,
      const PlayableResolution(
        url: 'https://example.com/audio/song.mp3?token=second',
        quality: AudioQuality.high,
      ),
    );
    final preview = await manager.sourceFor(
      song,
      const PreviewResolution(
        url: 'https://example.com/audio/song.mp3?token=preview',
        quality: AudioQuality.standard,
        endMs: 60000,
      ),
    );

    expect(first.file.path, second.file.path);
    expect(high.file.path, isNot(first.file.path));
    expect(preview.file.path, isNot(first.file.path));
  });

  test('audio cache accepts repeated Accept-Ranges response headers', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final serverSubscription = server.listen((request) {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('audio', 'mpeg')
        ..headers.add(HttpHeaders.acceptRangesHeader, 'bytes')
        ..headers.add(HttpHeaders.acceptRangesHeader, 'bytes')
        ..add(List<int>.generate(64, (index) => index))
        ..close();
    });
    addTearDown(() async {
      await serverSubscription.cancel();
      await server.close(force: true);
    });
    final directory = await Directory.systemTemp.createTemp(
      'kgmusic-range-header-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final source = LockCachingAudioSource(
      Uri.parse('http://${server.address.host}:${server.port}/song.mp3'),
      cacheFile: File('${directory.path}/song.mp3'),
    );

    final completed = source.downloadProgressStream
        .firstWhere((progress) => progress == 1)
        .then((_) {
          expect(
            File('${directory.path}/song.mp3').existsSync(),
            isTrue,
            reason: '100% must mean the final cache file is already available',
          );
        });
    final response = await source.request();
    final bytes = await response.stream.expand((chunk) => chunk).toList();

    expect(response.rangeRequestsSupported, isTrue);
    expect(bytes, hasLength(64));
    await completed;
    expect(await File('${directory.path}/song.mp3').readAsBytes(), bytes);
  });

  test(
    'non-seekable response enables random access only when cache is complete',
    () async {
      final remaining = Completer<void>();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async {
        if (!remaining.isCompleted) remaining.complete();
        await server.close(force: true);
      });
      server.listen((request) async {
        request.response
          ..bufferOutput = false
          ..headers.contentType = ContentType('audio', 'mpeg')
          ..contentLength = 8192
          ..add(List<int>.filled(4096, 0));
        await request.response.flush();
        await remaining.future;
        request.response.add(List<int>.filled(4096, 1));
        await request.response.close();
      });
      final directory = await Directory.systemTemp.createTemp(
        'kgmusic-seek-capability-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final manager = await AudioCacheManager.create(directory: directory);
      addTearDown(manager.dispose);
      final handle = await manager.sourceFor(
        song,
        PlayableResolution(
          url: 'http://${server.address.host}:${server.port}/seek.mp3',
          quality: AudioQuality.standard,
        ),
      );
      expect(handle.canSeek, isFalse);
      final done = handle.source.downloadProgressStream.firstWhere(
        (p) => p == 1,
      );
      final first = await handle.source
          .request(0)
          .timeout(const Duration(seconds: 3));
      expect(first.rangeRequestsSupported, isFalse);
      expect(handle.canSeek, isFalse);
      final data = first.stream.expand((bytes) => bytes).toList();
      remaining.complete();
      expect(await data, hasLength(8192));
      await done;
      // The progress observer attached before request() sees its broadcast
      // on an independent subscription, after the awaiting observer above.
      await Future<void>(() {});
      expect(handle.canSeek, isTrue);
      handle.release();
      expect(handle.canSeek, isFalse);
    },
  );

  test(
    'unused preparations release cache protection without starting a download',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kgmusic-unused-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final manager = await AudioCacheManager.create(
        directory: directory,
        maxBytes: 1,
      );
      addTearDown(manager.dispose);
      final handle = await manager.sourceFor(
        song,
        const PlayableResolution(
          url: 'https://example.com/unrequested.mp3',
          quality: AudioQuality.standard,
        ),
      );
      await handle.file.writeAsBytes([1, 2, 3]);
      await manager.prune();
      expect(await handle.file.exists(), isTrue);
      handle.release();
      await manager.prune();
      expect(await handle.file.exists(), isFalse);
    },
  );

  test('audio cache prunes least recently used completed files', () async {
    final directory = await Directory.systemTemp.createTemp('kgmusic-lru-');
    addTearDown(() => directory.delete(recursive: true));
    final manager = await AudioCacheManager.create(
      directory: directory,
      maxBytes: 10,
    );
    addTearDown(manager.dispose);
    final oldFile = File('${directory.path}/old.mp3');
    final newFile = File('${directory.path}/new.mp3');
    await oldFile.writeAsBytes(List.filled(8, 1));
    await newFile.writeAsBytes(List.filled(8, 2));
    await oldFile.setLastModified(DateTime(2025));
    await newFile.setLastModified(DateTime(2026));

    await manager.prune();

    expect(await oldFile.exists(), isFalse);
    expect(await newFile.exists(), isTrue);
  });

  test(
    'audio cache applies a smaller runtime limit and reports usage',
    () async {
      final directory = await Directory.systemTemp.createTemp('kgmusic-limit-');
      addTearDown(() => directory.delete(recursive: true));
      final manager = await AudioCacheManager.create(
        directory: directory,
        maxBytes: 100,
      );
      addTearDown(manager.dispose);
      final oldFile = File('${directory.path}/old.mp3');
      final newFile = File('${directory.path}/new.mp3');
      await oldFile.writeAsBytes(List.filled(8, 1));
      await newFile.writeAsBytes(List.filled(8, 2));
      await oldFile.setLastModified(DateTime(2025));
      await newFile.setLastModified(DateTime(2026));

      await manager.setMaxBytes(10);
      final usage = await manager.usage();

      expect(await oldFile.exists(), isFalse);
      expect(await newFile.exists(), isTrue);
      expect(usage.totalBytes, 8);
      expect(usage.maxBytes, 10);
    },
  );

  test(
    'runtime pruning defers the active song until playback changes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kgmusic-active-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final manager = await AudioCacheManager.create(
        directory: directory,
        maxBytes: 100,
      );
      addTearDown(manager.dispose);
      final activeFile = File('${directory.path}/active.mp3');
      await activeFile.writeAsBytes(List.filled(12, 1));
      manager.setActive(
        CachedAudioHandle(
          source: LockCachingAudioSource(
            Uri.parse('https://example.com/active.mp3'),
            cacheFile: activeFile,
          ),
          file: activeFile,
        ),
      );

      await manager.setMaxBytes(10);
      expect(await activeFile.exists(), isTrue);

      await _releaseActiveAndWatchDeletion(manager, activeFile);
      expect(await activeFile.exists(), isFalse);
    },
  );

  test(
    'cache clearing preserves the active file until playback changes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kgmusic-active-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final manager = await AudioCacheManager.create(directory: directory);
      addTearDown(manager.dispose);
      final expected = await manager.sourceFor(
        song,
        const PlayableResolution(
          url: 'https://example.com/audio/song.mp3',
          quality: AudioQuality.standard,
        ),
      );
      await expected.file.writeAsBytes(List.filled(8, 1));
      expected.release();
      final active = await manager.sourceFor(
        song,
        const PlayableResolution(
          url: 'https://example.com/audio/song.mp3',
          quality: AudioQuality.standard,
        ),
      );
      manager.setActive(active);

      await manager.clear();
      expect(await active.file.exists(), isTrue);

      await _releaseActiveAndWatchDeletion(manager, active.file);
      expect(await active.file.exists(), isFalse);
    },
  );
}

/// Observe the automatic cleanup. Explicitly calling prune/clear after the
/// release would mask a regression where setActive(null) never starts it.
Future<void> _releaseActiveAndWatchDeletion(
  AudioCacheManager manager,
  File file,
) async {
  final deleted = file.parent
      .watch(events: FileSystemEvent.delete)
      .timeout(const Duration(seconds: 5))
      .firstWhere((event) => event.path == file.path);
  manager.setActive(null);
  await deleted;
}
