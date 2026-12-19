// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/search_result_mapping.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/player/audio_player_port.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/player/playback_queue_store.dart';
import 'package:kgmusic/features/player/player_command.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'canonical search labels update the shared player without reloading',
    () async {
      final sdk = _MetadataSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      final hit = parseSongSearchHit(
        songA.copyWith(title: '<em>搜索</em>别名', artist: '<em>搜索歌手</em>'),
      ).song;
      await handler.playSong(hit, queueSongs: [hit, songB]);
      expect(player.playing, isTrue);
      expect(sdk.metadataRequests, [hit]);
      final before = handler.mediaItem.value!;
      expect(before.title, '搜索别名');
      expect(before.artist, '搜索歌手');
      final source = player.audioSource;
      const position = Duration(seconds: 42);
      await handler.seek(position);
      sdk.metadata.complete((title: '正式曲名', artist: '正式歌手'));
      await Future<void>.value();
      expect(handler.mediaItem.value?.title, '正式曲名');
      expect(handler.mediaItem.value?.artist, '正式歌手');
      expect(handler.mediaItem.value?.id, before.id);
      expect(handler.mediaItem.value?.duration, before.duration);
      expect(handler.queue.value.first.title, '正式曲名');
      expect(handler.queue.value.first.artist, '正式歌手');
      expect(handler.queue.value.last.title, songB.title);
      expect(player.audioSource, same(source));
      expect(player.position, position);
    },
  );

  test('late search metadata never relabels a subsequent song', () async {
    final sdk = _MetadataSdk();
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, []);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    final hit = songA.copyWith(needsCanonicalMetadata: true);
    await handler.playSong(hit, queueSongs: [hit, songB]);
    await handler.skipToNext();
    sdk.metadata.complete((title: '过期曲名', artist: '过期歌手'));
    await Future<void>.value();
    expect(handler.mediaItem.value?.title, songB.title);
    expect(handler.queue.value.first.title, hit.title);
    expect(sdk.metadataRequests, [hit]);
  });

  test(
    'failed canonical lookup leaves playback and search label usable',
    () async {
      final sdk = _MetadataSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      final hit = songA.copyWith(needsCanonicalMetadata: true);
      await handler.playSong(hit);
      sdk.metadata.completeError(const SocketException('offline'));
      await Future<void>.value();
      expect(handler.mediaItem.value?.title, hit.title);
      expect(player.playing, isTrue);
    },
  );

  test(
    'unavailable or preview-only search audio never requests metadata',
    () async {
      final sdk = _MetadataSdk()..unavailable = true;
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      final hit = songA.copyWith(needsCanonicalMetadata: true);
      await expectLater(
        handler.playSong(hit),
        throwsA(isA<MusicSdkException>()),
      );
      sdk
        ..unavailable = false
        ..preview = true;
      await handler.playSong(hit);
      expect(player.playing, isTrue);
      expect(sdk.metadataRequests, isEmpty);
    },
  );

  test(
    'repeated seek requires ready seekable source and clamps both preview boundaries',
    () async {
      final cache = _FakeAudioCache();
      final sdk = _FakePlayerSdk()..preview = true;
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, [], audioCache: cache);
      addTearDown(player.close);
      addTearDown(handler.dispose);

      await handler.playSong(songA);
      expect(handler.heldSeekSource, isNull);
      cache.canSeek = true;
      final source = handler.heldSeekSource!;
      const forward = Duration(seconds: 5);
      const backward = Duration(seconds: -5);
      expect(
        await handler.seekHeld(source, forward, stillRequested: () => false),
        isFalse,
      );
      expect(player.position, Duration.zero);
      expect(
        await handler.seekHeld(source, forward, stillRequested: () => true),
        isFalse,
      );
      expect(player.position, const Duration(milliseconds: 750));
      expect(handler.mediaItem.value?.id, songA.id);
      expect(
        await handler.seekHeld(source, backward, stillRequested: () => true),
        isFalse,
      );
      expect(player.position, Duration.zero);

      sdk.controlled = true;
      final replacing = handler.playSong(songB);
      await sdk.waitForResolution(songB);
      expect(handler.heldSeekSource, isNull);
      expect(
        await handler.seekHeld(source, forward, stillRequested: () => true),
        isFalse,
      );
      sdk.complete(songB, AudioQuality.standard);
      await replacing;
      expect(handler.heldSeekSource, isNot(same(source)));
      expect(
        await handler.seekHeld(source, forward, stillRequested: () => true),
        isFalse,
      );
      expect(player.position, Duration.zero);
    },
  );

  test(
    'a held seek waits for the committed decoder to finish buffering',
    () async {
      final cache = _FakeAudioCache()..canSeek = true;
      final player = _FakeAudioPlayer();
      final handler = _handler(_FakePlayerSdk(), player, [], audioCache: cache);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      final source = handler.heldSeekSource!;
      const step = Duration(seconds: 5);
      player.emitProcessing(ProcessingState.buffering);
      expect(handler.heldSeekSource, isNull);
      expect(
        await handler.seekHeld(source, step, stillRequested: () => true),
        isTrue,
      );
      expect(player.position, Duration.zero);
      player.emitProcessing(ProcessingState.ready);
      expect(
        await handler.seekHeld(source, step, stillRequested: () => true),
        isTrue,
      );
      expect(player.position, step);
    },
  );

  test(
    'held seek never uses catalog duration as a substitute for the decoder',
    () async {
      final cache = _FakeAudioCache()..canSeek = true;
      final player = _FakeAudioPlayer()..reportedDuration = null;
      final handler = _handler(_FakePlayerSdk(), player, [], audioCache: cache);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(
        const Song(
          id: 'catalog-duration',
          title: 'Declared duration',
          durationSecs: 180,
          hashes: AudioHashes(standard: 'catalog'),
        ),
      );
      expect(handler.mediaItem.value?.duration, isNotNull);
      expect(handler.heldSeekSource, isNull);
    },
  );

  test(
    'a direct request remains retryable with the original queue and order',
    () async {
      final sdk = _FakePlayerSdk()..unavailableSongIds.add(songB.id);
      final player = _FakeAudioPlayer();
      final history = <Song>[];
      final handler = _handler(sdk, player, history);
      addTearDown(player.close);
      addTearDown(handler.dispose);

      await expectLater(
        handler.playSong(
          songB,
          queueSongs: const [songA, songB],
          startOrder: PlaybackOrder.shuffle,
        ),
        throwsA(isA<MusicSdkException>()),
      );
      final issue = handler.playbackIssue!;
      expect(issue.kind, PlaybackIssueKind.unavailable);
      expect(issue.song.id, songB.id);
      expect(handler.mediaItem.value, isNull);
      expect(history, isEmpty);

      sdk.unavailableSongIds.clear();
      await handler.retryPlaybackIssue(issue);
      expect(handler.playbackIssue, isNull);
      expect(handler.songs, [songA, songB]);
      expect(handler.currentIndex, 1);
      expect(handler.queueState?.order, PlaybackOrder.shuffle);
      expect(history, [songB]);
    },
  );

  test(
    'a newer direct failure settles even while an older resolve is pending',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      sdk.controlled = true;
      final old = handler.playSong(songA);
      await sdk.waitForResolution(songA);
      sdk.unavailableSongIds.add(songB.id);
      await expectLater(
        handler.playSong(songB),
        throwsA(isA<MusicSdkException>()),
      );
      final issue = handler.playbackIssue!;
      expect(handler.qualityState.switching, isFalse);
      expect(issue.song.id, songB.id);
      sdk.completeUnavailable(songA);
      await old;
      expect(handler.playbackIssue, same(issue));
    },
  );

  test(
    'selected missing download retries the same version without network',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final downloads = _FakeDownloads()..missing = true;
      final handler = _handler(sdk, player, [], downloads: downloads);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      const old = Song(
        id: 'b',
        title: 'Old B',
        hashes: AudioHashes(high: 'old'),
      );
      await expectLater(
        handler.playSong(
          old,
          queueRequest: PlaybackQueueRequest.snapshot(
            title: 'Downloads',
            songs: const [songA, songB],
            kind: PlaybackQueueOriginKind.downloads,
            id: '42/b',
          ),
        ),
        throwsA(isA<MusicSdkException>()),
      );
      final issue = handler.playbackIssue!;
      expect(issue.kind, PlaybackIssueKind.downloadedFileMissing);
      downloads.missing = false;
      await handler.retryPlaybackIssue(issue);
      expect(handler.currentIndex, 1);
      expect(handler.mediaItem.value?.title, 'Old B');
      expect(handler.qualityState.actual, AudioQuality.high);
      expect(downloads.lastId, 42);
      expect(downloads.lastSong?.hashes.high, 'old');
      expect(sdk.requestedQualities, isEmpty);
    },
  );

  test(
    'a late startup exception can be read and retried without double history',
    () async {
      final player = _FakeAudioPlayer();
      final gate = player.playGate = Completer<void>();
      final history = <Song>[];
      final handler = _handler(_FakePlayerSdk(), player, history);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songB, queueSongs: const [songA, songB]);
      expect(handler.playbackIssue, isNull);
      await handler.seek(const Duration(seconds: 8));
      gate.completeError(StateError('native startup'));
      await Future<void>.delayed(Duration.zero);
      final issue = handler.playbackIssue!;
      expect(issue.kind, PlaybackIssueKind.startFailed);
      expect(issue.song.id, songB.id);
      expect(player.playing, isFalse);

      await handler.retryPlaybackIssue(issue);
      expect(handler.playbackIssue, isNull);
      expect(handler.currentIndex, 1);
      expect(history, [songB]);
      expect(player.playing, isTrue);
    },
  );

  test(
    'account changes invalidate rendered issues and ignore late startup',
    () async {
      final sdk = _FakePlayerSdk();
      final session = AccountSession()..update(await sdk.authState());
      final player = _FakeAudioPlayer();
      final gate = player.playGate = Completer<void>();
      final handler = _handler(sdk, player, [], accountSession: session);
      addTearDown(player.close);
      addTearDown(session.dispose);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      sdk.unavailableSongIds.add(songB.id);
      await expectLater(
        handler.playSong(songB),
        throwsA(isA<MusicSdkException>()),
      );
      final issue = handler.playbackIssue!;
      final cleared = handler.playbackIssueStream.first;
      session.invalidate();
      expect(await cleared, isNull);
      session.update(await sdk.authState());
      gate.completeError(StateError('old native startup'));
      await Future<void>.delayed(Duration.zero);
      await handler.retryPlaybackIssue(issue);
      expect(handler.playbackIssue, isNull);
      expect(handler.mediaItem.value?.id, songA.id);
      expect(player.initialPositions, hasLength(1));
    },
  );

  test('an explicit resolver denial is distinct from a trial ending', () async {
    final sdk = _FakePlayerSdk()..denied = true;
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, []);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    await expectLater(
      handler.playSong(songA),
      throwsA(isA<MusicSdkException>()),
    );
    expect(handler.playbackIssue?.kind, PlaybackIssueKind.denied);
    expect(handler.playbackIssue?.canRetry, isFalse);

    sdk.preview = true;
    await handler.playSong(songA);
    expect(handler.qualityState.preview, isTrue);
    final message = handler.messages.firstWhere((message) => message != null);
    player.emitPosition(const Duration(seconds: 2));
    expect(await message, '试听片段已结束');
    expect(handler.playbackIssue, isNull);
  });

  test('下载队列断网/切歌只读对应本地文件，且保留所选音质', () async {
    final sdk = _MetadataSdk()..unavailable = true;
    final player = _FakeAudioPlayer();
    final local = _FakeDownloads();
    final handler = MusicAudioHandler(
      sdk,
      (_) async {},
      _FakeAudioCache(),
      downloads: local,
      player: player,
      configureSession: () async {},
      observeLifecycle: false,
      restoreQueueOnStart: false,
    );
    addTearDown(player.close);
    addTearDown(handler.dispose);
    final hit = songA.copyWith(needsCanonicalMetadata: true);
    await handler.playSong(
      hit,
      queueRequest: PlaybackQueueRequest.snapshot(
        title: '已下载',
        songs: [hit, songB],
        kind: PlaybackQueueOriginKind.downloads,
        id: '42/${songA.id}',
      ),
    );
    expect(local.lastId, 42);
    expect((player.audioSource as UriAudioSource).uri.scheme, 'file');
    expect(handler.qualityState.actual, AudioQuality.high);
    await handler.seek(const Duration(seconds: 8));
    expect(player.position, const Duration(seconds: 8));
    await handler.skipToNext();
    expect(local.lastId, isNull);
    expect(handler.mediaItem.value?.id, songB.id);
    expect(local.released, 1);
    expect(sdk.metadataRequests, isEmpty);
    expect(sdk.requestedQualities, isEmpty);
  });

  test(
    'selected old offline version survives a newer queue snapshot',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final downloads = _FakeDownloads();
      final handler = _handler(sdk, player, [], downloads: downloads);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      final older = Song(
        id: songA.id,
        title: '旧资源',
        hashes: const AudioHashes(high: 'legacy-hash'),
      );
      final newer = Song(
        id: songA.id,
        title: '新资源',
        hashes: const AudioHashes(high: 'new-hash'),
      );
      await handler.playSong(
        older,
        queueRequest: PlaybackQueueRequest.snapshot(
          title: '已下载',
          songs: [newer, songB],
          kind: PlaybackQueueOriginKind.downloads,
          id: '42/${older.id}',
        ),
      );
      expect(downloads.lastId, 42);
      expect(downloads.lastSong?.hashes.high, 'legacy-hash');
      expect(handler.mediaItem.value?.title, '旧资源');
      await handler.setPlaybackQuality(AudioQuality.flac);
      expect(handler.qualityState.requested, AudioQuality.flac);
      expect(handler.qualityState.actual, AudioQuality.high);
      expect(
        downloads.released,
        0,
        reason: 'The preference must not reopen the file.',
      );
      expect(sdk.requestedQualities, isEmpty);
    },
  );

  test(
    'shuffle choice commits with its own source; a superseded load cannot apply it',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA, startOrder: PlaybackOrder.sequential);
      sdk.controlled = true;
      final pending = handler.playSong(
        songB,
        startOrder: PlaybackOrder.shuffle,
      );
      expect(handler.queueState!.order, PlaybackOrder.sequential);
      sdk.controlled = false;
      await handler.playSong(songA, startOrder: PlaybackOrder.repeatAll);
      sdk.complete(songB, AudioQuality.standard);
      await pending;
      expect(handler.mediaItem.value?.id, songA.id);
      expect(handler.queueState!.order, PlaybackOrder.repeatAll);
      await handler.playSong(songB, startOrder: PlaybackOrder.shuffle);
      expect(handler.mediaItem.value?.id, songB.id);
      expect(handler.queueState!.order, PlaybackOrder.shuffle);
    },
  );

  test('late song preparation preserves queue appends and edits', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, []);
    final source = _QueueSource();
    final request = PlaybackQueueRequest(
      origin: const PlaybackQueueOrigin(
        kind: PlaybackQueueOriginKind.search,
        title: 'Search',
      ),
      songs: const [songA, songB],
      source: source,
      hasMore: true,
      nextPage: 2,
      pageSize: 2,
    );
    await handler.playSong(songA, queueRequest: request);
    sdk.controlled = true;
    final switching = handler.skipToQueueItem(1);
    await sdk.waitForResolution(songB);
    await handler.moveQueueItem(1, 0);
    await handler.loadMoreQueue();
    sdk.complete(songB, AudioQuality.standard);
    await switching;
    expect(handler.songs.map((song) => song.id), ['b', 'a', 'c']);
    expect(handler.currentIndex, 0);
    await handler.dispose();
    await player.close();
  });

  test(
    'overlapping remote pages preserve queue removals and find new songs',
    () async {
      final player = _FakeAudioPlayer();
      final handler = _handler(_FakePlayerSdk(), player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      final source = _QueueSource()
        ..pages.addAll({
          1: const PlaybackQueuePage(
            page: 1,
            pageSize: 2,
            songs: [songA, songB],
            hasMore: true,
          ),
          2: const PlaybackQueuePage(
            page: 2,
            pageSize: 2,
            songs: [
              songB,
              Song(id: 'd', title: 'D', hashes: AudioHashes()),
            ],
            hasMore: false,
          ),
        });
      await handler.playSong(
        songA,
        queueRequest: PlaybackQueueRequest(
          origin: const PlaybackQueueOrigin(
            kind: PlaybackQueueOriginKind.libraryPlaylist,
            title: 'Library',
          ),
          songs: const [songA, songB],
          source: source,
          hasMore: true,
          pageSize: 2,
        ),
      );
      await handler.removeQueueItemAt(1);
      await handler.loadMoreQueue();
      expect(source.requestedPages, [1, 2]);
      expect(handler.songs.map((song) => song.id), ['a', 'd']);
      expect(handler.queueState?.hasMore, isFalse);
    },
  );

  test('explicit queue edits preserve playback during paging', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, []);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    final source = _QueueSource()..gate = Completer<PlaybackQueuePage>();
    await handler.playSong(
      songA,
      queueRequest: PlaybackQueueRequest(
        origin: const PlaybackQueueOrigin(
          kind: PlaybackQueueOriginKind.search,
          title: 'Search',
        ),
        songs: const [songA, songB],
        source: source,
        hasMore: true,
      ),
    );
    await handler.seek(const Duration(seconds: 43));
    final target = handler.queueEditTarget;
    final paging = handler.loadMoreQueue();

    expect(
      await handler.insertQueueSong(
        songC,
        PlaybackQueuePlacement.next,
        target: target,
      ),
      PlaybackQueueEditResult.changed,
    );
    expect(
      await handler.insertQueueSong(
        songC,
        PlaybackQueuePlacement.end,
        target: target,
      ),
      PlaybackQueueEditResult.unchanged,
    );
    expect(handler.mediaItem.value?.id, songA.id);
    expect(handler.position, const Duration(seconds: 43));
    expect(sdk.requestedQualities, hasLength(1));
    source.gate!.complete(
      const PlaybackQueuePage(
        page: 1,
        pageSize: 3,
        songs: [songC, songD],
        hasMore: false,
      ),
    );
    await paging;
    expect(handler.songs.map((song) => song.id), ['a', 'c', 'b', 'd']);

    await handler.skipToNext();
    expect(handler.mediaItem.value?.id, songC.id);
  });

  test('queue edit cannot cross an in-flight track or a new account', () async {
    const account = AuthSnapshot(
      authenticated: true,
      fingerprintRegistered: true,
      userId: 1,
    );
    final session = AccountSession()..update(account);
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, [], accountSession: session);
    addTearDown(session.dispose);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    await handler.playSong(songA, queueSongs: const [songA, songB]);
    final target = handler.queueEditTarget;
    sdk.controlled = true;
    final skip = handler.skipToNext();
    await sdk.waitForResolution(songB);
    expect(
      await handler.insertQueueSong(
        songC,
        PlaybackQueuePlacement.next,
        target: target,
      ),
      PlaybackQueueEditResult.busy,
    );
    sdk.complete(songB, AudioQuality.standard);
    await skip;
    session.invalidate();
    session.update(account);
    expect(
      await handler.insertQueueSong(
        songC,
        PlaybackQueuePlacement.next,
        target: target,
      ),
      PlaybackQueueEditResult.stale,
    );
    expect(handler.songs, const [songA, songB]);
  });

  test(
    'first queued song is available for Play without starting automatically',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      expect(
        await handler.insertQueueSong(
          songA,
          PlaybackQueuePlacement.end,
          target: handler.queueEditTarget,
        ),
        PlaybackQueueEditResult.changed,
      );
      expect(handler.songs, const [songA]);
      expect(handler.mediaItem.value?.id, songA.id);
      expect(sdk.requestedQualities, isEmpty);
      expect(player.playing, isFalse);

      await handler.play();
      expect(player.playing, isTrue);
      expect(sdk.requestedQualities, hasLength(1));
      await handler.setPlaybackOrder(PlaybackOrder.shuffle);
      expect(
        handler.supportsQueuePlacement(PlaybackQueuePlacement.next),
        isFalse,
      );
      expect(
        handler.supportsQueuePlacement(PlaybackQueuePlacement.end),
        isTrue,
      );
    },
  );

  test('a manually assembled queue restores without autoplay', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final store = PlaybackQueueStore(database);
    addTearDown(database.close);

    MusicAudioHandler create(_FakePlayerSdk sdk, _FakeAudioPlayer player) =>
        MusicAudioHandler(
          sdk,
          (_) async {},
          _FakeAudioCache(),
          queueStore: store,
          player: player,
          configureSession: () async {},
          observeLifecycle: false,
        );
    final initialPlayer = _FakeAudioPlayer();
    addTearDown(initialPlayer.close);
    final first = create(_FakePlayerSdk(), initialPlayer);
    addTearDown(first.dispose);
    await first.insertQueueSong(
      songA,
      PlaybackQueuePlacement.end,
      target: first.queueEditTarget,
    );
    await first.insertQueueSong(
      songB,
      PlaybackQueuePlacement.end,
      target: first.queueEditTarget,
    );
    await first.dispose();

    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    addTearDown(player.close);
    final restored = create(sdk, player);
    addTearDown(restored.dispose);
    await restored.queue.firstWhere((queue) => queue.isNotEmpty);
    expect(restored.songs.map((song) => (song.id, song.hashes.standard)), [
      (songA.id, songA.hashes.standard),
      (songB.id, songB.hashes.standard),
    ]);
    expect(restored.mediaItem.value?.id, songA.id);
    expect(restored.position, Duration.zero);
    expect(sdk.requestedQualities, isEmpty);
    expect(player.playing, isFalse);
  });

  test('clearing the old source cannot wipe the next play command', () async {
    final player = _FakeAudioPlayer();
    final handler = _handler(_FakePlayerSdk(), player, []);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    await handler.playSong(songA);
    final stop = player.stopGate = Completer<void>();
    player.stopEntered = Completer<void>();

    final clearing = handler.clearQueue();
    await player.stopEntered!.future;
    final next = handler.playSong(songB);
    await Future<void>.delayed(Duration.zero);
    expect(handler.mediaItem.value?.id, songA.id);
    stop.complete();
    await Future.wait([next, clearing]);

    expect(handler.mediaItem.value?.id, songB.id);
    expect(player.playing, isTrue);
  });

  test('late playback resolution cannot retry under the next login', () async {
    const account = AuthSnapshot(
      authenticated: true,
      fingerprintRegistered: true,
      userId: 1,
    );
    final session = AccountSession()..update(account);
    final sdk = _FakePlayerSdk()..controlled = true;
    final player = _FakeAudioPlayer();
    final handler = _handler(sdk, player, [], accountSession: session);
    addTearDown(session.dispose);
    addTearDown(player.close);
    addTearDown(handler.dispose);

    final pending = handler.playSong(songA);
    session.invalidate();
    session.update(account);
    sdk.controlled = false;
    sdk.completeUnavailable(songA);
    await pending;

    expect(sdk.requestedQualities, hasLength(1));
    expect(handler.mediaItem.value, isNull);
  });

  test('pending history I/O does not block a source switch', () async {
    final player = _FakeAudioPlayer();
    final write = Completer<void>();
    final started = Completer<void>();
    final handler = _handler(
      _FakePlayerSdk(),
      player,
      [],
      recordPlayed: (song) {
        if (song.id != songA.id) return Future.value();
        started.complete();
        return write.future;
      },
    );
    addTearDown(player.close);
    addTearDown(() async {
      if (!write.isCompleted) write.complete();
      await handler.dispose();
    });
    final first = handler.playSong(songA);
    await started.future;
    final second = handler.playSong(songB);
    await Future.wait([first, second]).timeout(const Duration(seconds: 2));

    expect(handler.mediaItem.value?.id, songB.id);
    expect(player.playing, isTrue);
    expect(write.isCompleted, isFalse);
  });

  test(
    'a device challenge allows only one playback registration retry',
    () async {
      final sdk = _FakePlayerSdk()..registrationRequired = true;
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await expectLater(
        handler.playSong(songA),
        throwsA(isA<MusicSdkException>()),
      );
      expect(sdk.deviceRegistrations, 1);
      expect(sdk.requestedQualities, hasLength(2));
      expect(handler.mediaItem.value, isNull);
    },
  );

  test('failed end-of-queue prefetch stops until an explicit retry', () async {
    final player = _FakeAudioPlayer();
    final handler = _handler(_FakePlayerSdk(), player, []);
    final source = _QueueSource()..failure = true;
    final failedPrefetch = handler.queueStateStream.firstWhere(
      (state) => state?.error != null,
    );
    await handler.playSong(
      songA,
      queueRequest: PlaybackQueueRequest(
        origin: const PlaybackQueueOrigin(
          kind: PlaybackQueueOriginKind.search,
          title: 'Search',
        ),
        songs: const [songA],
        source: source,
        nextPage: 2,
        hasMore: true,
        pageSize: 1,
      ),
    );
    await failedPrefetch;
    // Let the failed load's whenComplete run before checking that it did
    // not schedule another automatic prefetch.
    await Future<void>(() {});
    expect(source.calls, 1);
    expect(handler.queueState?.error, isNotNull);
    source.failure = false;
    await handler.loadMoreQueue();
    expect(source.calls, 2);
    expect(handler.queueState?.error, isNull);
    await handler.dispose();
    await player.close();
  });

  test(
    'clearing a queue publishes an empty state to existing listeners',
    () async {
      final player = _FakeAudioPlayer();
      final handler = _handler(_FakePlayerSdk(), player, []);
      await handler.playSong(songA);
      final empty = handler.queueStateStream.firstWhere(
        (state) => state == null,
      );
      await handler.clearQueue();
      expect(await empty, isNull);
      expect(handler.songs, isEmpty);
      await handler.dispose();
      await player.close();
    },
  );

  test(
    'preview bounds apply again after replay and clamp system seeks',
    () async {
      final sdk = _FakePlayerSdk()..preview = true;
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      await handler.playSong(songA);
      Future<void> reachPreviewEnd() async {
        final notice = handler.messages.firstWhere(
          (message) => message != null,
        );
        player.emitPosition(const Duration(seconds: 1));
        await notice;
      }

      await reachPreviewEnd();
      expect(player.playing, isFalse);
      await handler.play();
      expect(player.position, Duration.zero);
      expect(player.playing, isTrue);
      await reachPreviewEnd();
      expect(player.playing, isFalse);
      await handler.seek(const Duration(seconds: 20));
      expect(player.position, const Duration(seconds: 1));
      expect(player.playing, isFalse);
      await handler.dispose();
      await player.close();
    },
  );

  test('stale playback preparation cannot replace a newer song', () async {
    final sdk = _FakePlayerSdk()..controlled = true;
    final player = _FakeAudioPlayer();
    final history = <Song>[];
    final handler = _handler(sdk, player, history);

    final first = handler.playSong(songA, queueSongs: const [songA, songB]);
    final second = handler.playSong(songB, queueSongs: const [songA, songB]);
    await Future.wait([
      sdk.waitForResolution(songA),
      sdk.waitForResolution(songB),
    ]);

    sdk.complete(songB, AudioQuality.standard);
    await second;
    sdk.complete(songA, AudioQuality.standard);
    await first;

    expect(handler.currentIndex, 1);
    expect(handler.songs[handler.currentIndex], songB);
    expect(player.initialPositions, [Duration.zero]);
    expect(history, [songB]);
    await player.close();
  });

  test(
    'quality switching keeps position and does not duplicate history',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final history = <Song>[];
      final handler = _handler(sdk, player, history);

      await handler.playSong(songA);
      player.positionValue = const Duration(seconds: 31);
      await handler.setPlaybackQuality(AudioQuality.high);

      expect(player.initialPositions, [
        Duration.zero,
        const Duration(seconds: 31),
      ]);
      expect(player.playing, isTrue);
      expect(history, [songA]);
      expect(handler.qualityState.actual, AudioQuality.high);
      await player.close();
    },
  );

  test('restored default quality is used for the first playback', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final history = <Song>[];
    final handler = _handler(
      sdk,
      player,
      history,
      initialQuality: AudioQuality.flac,
    );

    await handler.playSong(songA);

    expect(sdk.requestedQualities, [AudioQuality.flac]);
    expect(handler.qualityState.requested, AudioQuality.flac);
    await player.close();
  });

  test('dispose releases the player exactly once', () async {
    final player = _FakeAudioPlayer();
    final handler = _handler(_FakePlayerSdk(), player, <Song>[]);

    await handler.dispose();
    await handler.dispose();

    expect(player.disposeCount, 1);
    await player.close();
  });

  test('failed quality switch restores the persisted preference', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final history = <Song>[];
    final persisted = <AudioQuality>[];
    final handler = _handler(
      sdk,
      player,
      history,
      persistPreferredQuality: (quality) async => persisted.add(quality),
    );
    await handler.playSong(songA);
    sdk.unavailable = true;

    await expectLater(
      handler.setPlaybackQuality(AudioQuality.high),
      throwsA(isA<MusicSdkException>()),
    );

    expect(persisted, [AudioQuality.high, AudioQuality.standard]);
    expect(handler.qualityState.requested, AudioQuality.standard);
    expect(handler.qualityState.actual, AudioQuality.standard);
    await player.close();
  });

  test(
    'the latest quality is written last and used by the following track',
    () async {
      final firstWrite = Completer<void>();
      final writingHigh = Completer<void>();
      final saved = <AudioQuality>[];
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(
        sdk,
        player,
        [],
        persistPreferredQuality: (quality) async {
          if (quality == AudioQuality.high) {
            writingHigh.complete();
            await firstWrite.future;
          }
          saved.add(quality);
        },
      );
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA, queueSongs: const [songA, songB]);
      final old = handler.setPlaybackQuality(AudioQuality.high);
      await writingHigh.future;
      final latest = handler.setPlaybackQuality(AudioQuality.flac);
      await Future<void>.delayed(Duration.zero);
      expect(saved, isEmpty);
      firstWrite.complete();
      await Future.wait([old, latest]);
      expect(saved, [AudioQuality.high, AudioQuality.flac]);
      expect(handler.qualityState.actual, AudioQuality.flac);
      await handler.skipToNext();
      expect(sdk.requestedQualities, [
        AudioQuality.standard,
        AudioQuality.flac,
        AudioQuality.flac,
      ]);
    },
  );

  test(
    'an older failed quality reload cannot revert a pending newer preference',
    () async {
      final newerWrite = Completer<void>();
      final writingFlac = Completer<void>();
      final saved = <AudioQuality>[];
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(
        sdk,
        player,
        [],
        persistPreferredQuality: (quality) async {
          if (quality == AudioQuality.flac) {
            writingFlac.complete();
            await newerWrite.future;
          }
          saved.add(quality);
        },
      );
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      sdk.controlled = true;
      final old = handler.setPlaybackQuality(AudioQuality.high);
      await sdk.waitForResolution(songA);
      expect(sdk.requestedQualities.last, AudioQuality.high);

      final latest = handler.setPlaybackQuality(AudioQuality.flac);
      await writingFlac.future;
      sdk.unavailable = true;
      sdk.completeUnavailable(songA);
      await old;
      expect(saved, [AudioQuality.high]);
      sdk.unavailable = false;
      sdk.controlled = false;
      await handler.seek(const Duration(seconds: 72));
      await handler.pause();
      newerWrite.complete();
      await latest;
      expect(saved, [AudioQuality.high, AudioQuality.flac]);
      expect(handler.qualityState.actual, AudioQuality.flac);
      expect(player.position, const Duration(seconds: 72));
      expect(player.playing, isFalse);
    },
  );

  test(
    'a late native quality success cannot commit after a newer intent',
    () async {
      final nextWrite = Completer<void>();
      final player = _FakeAudioPlayer();
      final handler = _handler(
        _FakePlayerSdk(),
        player,
        [],
        persistPreferredQuality: (quality) async {
          if (quality == AudioQuality.flac) await nextWrite.future;
        },
      );
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      final initialSource = player.audioSource;
      await handler.seek(const Duration(seconds: 72));
      final loading = player.sourceGate = Completer<void>();
      final entered = player.sourceEntered = Completer<void>();
      final old = handler.setPlaybackQuality(AudioQuality.high);
      await entered.future;
      final latest = handler.setPlaybackQuality(AudioQuality.flac);
      loading.complete();
      await old;
      expect(player.audioSource, same(initialSource));
      expect(player.position, const Duration(seconds: 72));
      expect(handler.qualityState.actual, AudioQuality.standard);
      nextWrite.complete();
      await latest;
      expect(handler.qualityState.actual, AudioQuality.flac);
    },
  );

  for (final pauseDuringLoad in [false, true]) {
    test('removing a loading track restores the prior source, time, and '
        '${pauseDuringLoad ? "latest pause" : "playback"}', () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final history = <Song>[];
      final handler = _handler(sdk, player, history);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA, queueSongs: const [songA, songB]);
      final source = player.audioSource;
      await handler.seek(const Duration(seconds: 72));
      final loading = player.sourceGate = Completer<void>();
      final entered = player.sourceEntered = Completer<void>();
      final switching = handler.skipToQueueItem(1);
      await entered.future;
      await handler.removeQueueItemAt(1);
      if (pauseDuringLoad) await handler.pause();
      loading.complete();
      await switching;
      expect(handler.mediaItem.value?.id, songA.id);
      expect(handler.songs, [songA]);
      expect(history, [songA]);
      expect(player.audioSource, same(source));
      expect(handler.position, const Duration(seconds: 72));
      expect(player.playing, !pauseDuringLoad);
    });
  }

  test(
    'an account switch while restoring a source cannot start old audio',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final session = AccountSession()..update(await sdk.authState());
      final handler = _handler(sdk, player, [], accountSession: session);
      addTearDown(session.dispose);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA, queueSongs: const [songA, songB]);
      final loading = player.sourceGate = Completer<void>();
      final loadingEntered = player.sourceEntered = Completer<void>();
      final switching = handler.skipToQueueItem(1);
      await loadingEntered.future;
      await handler.removeQueueItemAt(1);
      final restoring = player.sourceGate = Completer<void>();
      final restoringEntered = player.sourceEntered = Completer<void>();
      loading.complete();
      await restoringEntered.future;
      final startsBefore = player.starts;
      session.update(
        const AuthSnapshot(
          authenticated: true,
          userId: 2,
          fingerprintRegistered: true,
        ),
      );
      restoring.complete();
      await switching;
      expect(player.starts, startsBefore);
      expect(player.playing, isFalse);
      expect(player.processingState, ProcessingState.idle);
    },
  );

  for (final order in [PlaybackOrder.repeatAll, PlaybackOrder.shuffle]) {
    test(
      '$order explicitly pauses and rewinds after all alternatives fail',
      () async {
        final sdk = _FakePlayerSdk()..unavailableSongIds.add(songB.id);
        final player = _FakeAudioPlayer();
        final handler = _handler(sdk, player, []);
        addTearDown(player.close);
        addTearDown(handler.dispose);
        await handler.playSong(
          songA,
          queueSongs: const [songA, songB],
          startOrder: order,
        );
        final rewound = handler.positionStream.firstWhere(
          (position) => position == Duration.zero,
        );
        player.emitPosition(const Duration(minutes: 3));
        player.emitCompleted();
        await rewound;
        expect(sdk.requestedQualities, hasLength(3));
        expect(handler.mediaItem.value?.id, songA.id);
        expect(player.position, Duration.zero);
        expect(player.playing, isFalse);
        expect(handler.playbackState.value.playing, isFalse);
        expect(handler.playbackIssue, isNull);
      },
    );
  }

  test(
    'a control consumes precisely its already reported playback failure',
    () async {
      final sdk = _FakePlayerSdk()..unavailableSongIds.add(songB.id);
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA, queueSongs: const [songA, songB]);

      await playerCommand(handler, handler.skipToNext)();
      expect(handler.playbackIssue?.kind, PlaybackIssueKind.unavailable);
      expect(handler.playbackIssue?.song, songB);

      final unrelated = StateError('unrelated control failure');
      await expectLater(
        playerCommand(handler, () async => throw unrelated)(),
        throwsA(same(unrelated)),
      );
    },
  );

  test('completed audio advances to the next queue item', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final history = <Song>[];
    final handler = _handler(sdk, player, history);

    final advanced = handler.mediaItem.firstWhere(
      (item) => item?.id == songB.id,
    );
    await handler.playSong(songA, queueSongs: const [songA, songB]);
    player.emitCompleted();
    await advanced;

    expect(handler.currentIndex, 1);
    expect(handler.songs[handler.currentIndex], songB);
    expect(history, [songA, songB]);
    await player.close();
  });

  for (final automatic in [true, false]) {
    test(
      'an old ${automatic ? "completion" : "skip"} cannot pause a new source',
      () async {
        final player = _FakeAudioPlayer();
        final handler = _handler(_FakePlayerSdk(), player, []);
        addTearDown(player.close);
        addTearDown(handler.dispose);
        final source = _QueueSource()..gate = Completer<PlaybackQueuePage>();
        await handler.playSong(
          songA,
          queueRequest: PlaybackQueueRequest(
            origin: const PlaybackQueueOrigin(
              kind: PlaybackQueueOriginKind.search,
              title: 'A',
            ),
            songs: const [songA],
            source: source,
            hasMore: true,
            nextPage: 2,
            pageSize: 1,
          ),
        );
        final pendingPage = handler.loadMoreQueue();
        Future<void>? pendingSkip;
        if (automatic) {
          player.emitCompleted();
        } else {
          pendingSkip = handler.skipToNext();
        }
        // Flush delivery of the completion event before replacing the queue.
        await Future<void>.delayed(Duration.zero);
        await handler.playSong(songB);
        player.emitPosition(const Duration(seconds: 15));
        source.gate!.complete(
          const PlaybackQueuePage(
            page: 2,
            pageSize: 1,
            songs: [],
            hasMore: false,
          ),
        );
        await pendingPage;
        await pendingSkip;
        await Future<void>.delayed(Duration.zero);

        expect(handler.mediaItem.value?.id, songB.id);
        expect(player.playing, isTrue);
        expect(player.position, const Duration(seconds: 15));
      },
    );
  }

  test(
    'repeat all rewinds a completed one-song queue without loading it again',
    () async {
      final player = _FakeAudioPlayer();
      final handler = _handler(_FakePlayerSdk(), player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      await handler.setPlaybackOrder(PlaybackOrder.repeatAll);

      player.emitPosition(const Duration(minutes: 3));
      player.emitCompleted();
      await Future<void>.delayed(Duration.zero);

      expect(player.playing, isTrue);
      expect(player.position, Duration.zero);
      expect(player.initialPositions, hasLength(1));
    },
  );

  test('a current completion skips an unavailable song', () async {
    const songC = Song(
      id: 'c',
      title: 'C',
      hashes: AudioHashes(standard: 'c'),
    );
    final player = _FakeAudioPlayer();
    final sdk = _FakePlayerSdk()..unavailableSongIds.add(songB.id);
    final handler = _handler(sdk, player, []);
    addTearDown(player.close);
    addTearDown(handler.dispose);
    await handler.playSong(songA, queueSongs: const [songA, songB, songC]);

    final advanced = handler.mediaItem.firstWhere(
      (item) => item?.id == songC.id,
    );
    player.emitCompleted();
    await advanced;

    expect(handler.mediaItem.value?.id, songC.id);
    expect(handler.playbackIssue, isNull);
  });

  for (final seekBeforePlay in [false, true]) {
    test(
      'restored position survives ${seekBeforePlay ? "seek before play" : "close before play"}',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final store = PlaybackQueueStore(db);
        final player = _FakeAudioPlayer();
        addTearDown(db.close);
        addTearDown(player.close);
        await store.write(
          1,
          PlaybackQueueSnapshot(
            request: PlaybackQueueRequest.snapshot(
              title: 'A',
              songs: const [songA],
            ),
            currentIndex: 0,
            order: PlaybackOrder.sequential,
            positionMs: 56000,
          ),
        );
        final handler = MusicAudioHandler(
          _FakePlayerSdk(),
          (_) async {},
          _FakeAudioCache(),
          player: player,
          queueStore: store,
          configureSession: () async {},
          observeLifecycle: false,
        );
        addTearDown(handler.dispose);
        await handler.queue.firstWhere((queue) => queue.isNotEmpty);
        expect(handler.position, const Duration(seconds: 56));
        if (seekBeforePlay) {
          final update = handler.positionStream.first;
          await handler.seek(const Duration(seconds: 84));
          expect(await update, const Duration(seconds: 84));
          expect(
            handler.playbackState.value.updatePosition,
            const Duration(seconds: 84),
          );
          await handler.play();
          expect(player.initialPositions.single, const Duration(seconds: 84));
        }
        await handler.dispose();

        final snapshot = await store.read(1);
        expect(snapshot?.positionMs, seekBeforePlay ? 84000 : 56000);
      },
    );
  }

  test(
    'a pause during preparation prevents the new source from autoplaying',
    () async {
      final sdk = _FakePlayerSdk();
      final player = _FakeAudioPlayer();
      final handler = _handler(sdk, player, []);
      addTearDown(player.close);
      addTearDown(handler.dispose);
      await handler.playSong(songA);
      sdk.controlled = true;
      final switchSong = handler.playSong(songB);
      await sdk.waitForResolution(songB);

      await handler.pause();
      sdk.complete(songB, AudioQuality.standard);
      await switchSong;

      expect(handler.mediaItem.value?.id, songB.id);
      expect(player.playing, isFalse);
    },
  );

  test('推荐画像会话跨音质切换保留并在换歌时结束', () async {
    final sdk = _FakePlayerSdk();
    final player = _FakeAudioPlayer();
    final history = <Song>[];
    final recommendation = <Song>[];
    final handler = _handler(
      sdk,
      player,
      history,
      recommendation: recommendation,
    );

    await handler.playSong(songA);
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await handler.setPlaybackQuality(AudioQuality.high);
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await handler.playSong(songB, queueSongs: const [songA, songB]);

    expect(history, [songA, songB]);
    expect(recommendation, [songA]);
    await player.close();
  });
}

MusicAudioHandler _handler(
  _FakePlayerSdk sdk,
  _FakeAudioPlayer player,
  List<Song> history, {
  List<Song>? recommendation,
  AccountSession? accountSession,
  Future<void> Function(Song)? recordPlayed,
  AudioQuality initialQuality = AudioQuality.standard,
  DownloadManager? downloads,
  AudioCache? audioCache,
  Future<void> Function(AudioQuality)? persistPreferredQuality,
}) => MusicAudioHandler(
  sdk,
  recordPlayed ?? (song) async => history.add(song),
  audioCache ?? _FakeAudioCache(),
  accountSession: accountSession,
  downloads: downloads,
  recordRecommendationPlayback:
      (song, {required listened, required sourceBits}) async =>
          recommendation?.add(song),
  player: player,
  configureSession: () async {},
  initialQuality: initialQuality,
  persistPreferredQuality: persistPreferredQuality,
  observeLifecycle: false,
  restoreQueueOnStart: false,
);

class _FakePlayerSdk implements PlayerSdk {
  bool controlled = false;
  bool unavailable = false;
  final unavailableSongIds = <String>{};
  bool preview = false;
  bool denied = false;
  bool registrationRequired = false;
  int deviceRegistrations = 0;
  final Map<String, Completer<PlaybackResolution>> _resolutions = {};
  final _resolutionStarts = <String, Completer<void>>{};
  final List<AudioQuality> requestedQualities = [];

  Future<void> waitForResolution(Song song) => _resolutions.containsKey(song.id)
      ? Future<void>.value()
      : (_resolutionStarts[song.id] ??= Completer<void>()).future;

  void complete(Song song, AudioQuality quality) {
    _resolutions.remove(song.id)!.complete(_resolution(song, quality));
  }

  void completeUnavailable(Song song) =>
      _resolutions.remove(song.id)!.complete(const UnavailableResolution());

  @override
  Future<PlaybackResolution> resolve(
    Song song, {
    AudioQuality quality = AudioQuality.standard,
    bool freePreview = false,
  }) {
    requestedQualities.add(quality);
    if (registrationRequired) {
      return Future.error(
        const MusicSdkException(
          'Device challenge',
          deviceRegistrationRequired: true,
        ),
      );
    }
    if (denied && !freePreview) return Future.value(const DeniedResolution());
    if ((denied && !preview) ||
        unavailable ||
        unavailableSongIds.contains(song.id)) {
      return Future.value(const UnavailableResolution());
    }
    if (!controlled) return Future.value(_resolution(song, quality));
    final result = _resolutions[song.id] ??= Completer();
    _resolutionStarts.remove(song.id)?.complete();
    return result.future;
  }

  PlayableResolution _resolution(Song song, AudioQuality quality) => preview
      ? PreviewResolution(
          url: 'https://audio.example/${song.id}.mp3',
          quality: quality,
          endMs: 1000,
        )
      : PlayableResolution(
          url: 'https://audio.example/${song.id}/${quality.name}.mp3',
          quality: quality,
          durationSecs: 180,
        );

  @override
  Future<AuthSnapshot> authState() async => const AuthSnapshot(
    authenticated: true,
    userId: 1,
    fingerprintRegistered: true,
  );

  @override
  Future<AuthSnapshot> registerDevice() {
    deviceRegistrations++;
    return authState();
  }
}

class _MetadataSdk extends _FakePlayerSdk implements PlaybackMetadataLookup {
  final metadata = Completer<({String? title, String? artist})?>();
  final metadataRequests = <Song>[];

  @override
  Future<({String? title, String? artist})?> trackMetadata(Song song) {
    metadataRequests.add(song);
    return metadata.future;
  }
}

class _FakeAudioCache implements AudioCache {
  CachedAudioHandle? active;
  bool canSeek = false;

  @override
  Future<CachedAudioHandle> sourceFor(
    Song song,
    PlayableResolution resolution,
  ) async => CachedAudioHandle(
    source: LockCachingAudioSource(
      Uri.parse(resolution.url),
      cacheFile: File('${Directory.systemTemp.path}/${song.id}.mp3'),
    ),
    file: File('${Directory.systemTemp.path}/${song.id}.mp3'),
    seekCapability: () => canSeek,
  );

  @override
  void setActive(CachedAudioHandle? handle) => active = handle;
}

class _FakeAudioPlayer implements AudioPlayerPort {
  final _events = StreamController<PlaybackEvent>.broadcast();
  final _processing = StreamController<ProcessingState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _durations = StreamController<Duration?>.broadcast();
  final _buffered = StreamController<Duration>.broadcast();

  final List<Duration?> initialPositions = [];
  AudioSource? audioSource;
  PlaybackEvent _event = PlaybackEvent();
  ProcessingState _state = ProcessingState.idle;
  bool _playing = false;
  Duration positionValue = Duration.zero;
  int disposeCount = 0;
  Completer<void>? stopEntered;
  Completer<void>? stopGate;
  Completer<void>? playGate;
  Completer<void>? sourceGate;
  Completer<void>? sourceEntered;
  int starts = 0;
  Duration? reportedDuration = const Duration(minutes: 3);

  @override
  Stream<PlaybackEvent> get playbackEventStream => _events.stream;
  @override
  Stream<ProcessingState> get processingStateStream => _processing.stream;
  @override
  Stream<Duration> get positionStream => _positions.stream;
  @override
  Stream<Duration?> get durationStream => _durations.stream;
  @override
  Stream<Duration> get bufferedPositionStream => _buffered.stream;
  @override
  PlaybackEvent get playbackEvent => _event;
  @override
  ProcessingState get processingState => _state;
  @override
  bool get playing => _playing;
  @override
  Duration get position => positionValue;
  @override
  double get speed => 1;
  double _volume = 1;
  @override
  double get volume => _volume;
  @override
  Stream<double> get volumeStream => const Stream.empty();
  @override
  Future<void> setVolume(double volume) async => _volume = volume;

  @override
  Future<Duration?> setAudioSource(
    AudioSource source, {
    Duration? initialPosition,
  }) async {
    audioSource = source;
    initialPositions.add(initialPosition);
    positionValue = initialPosition ?? Duration.zero;
    if (sourceGate case final gate?) {
      sourceGate = null;
      sourceEntered?.complete();
      await gate.future;
    }
    _emit(ProcessingState.ready);
    _durations.add(reportedDuration);
    return reportedDuration;
  }

  @override
  Future<void> play() async {
    final gate = playGate;
    playGate = null;
    _playing = true;
    starts++;
    _emit(_state);
    if (gate != null) await gate.future;
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _emit(_state);
  }

  @override
  Future<void> seek(Duration position) async {
    positionValue = position;
    _positions.add(position);
    _emit(_state);
  }

  @override
  Future<void> stop() async {
    if (stopGate case final gate?) {
      stopGate = null;
      stopEntered?.complete();
      await gate.future;
    }
    _playing = false;
    _emit(ProcessingState.idle);
  }

  @override
  Future<void> dispose() async {
    disposeCount += 1;
  }

  void emitPosition(Duration position) {
    positionValue = position;
    _positions.add(position);
  }

  void emitCompleted() => _emit(ProcessingState.completed);

  void emitProcessing(ProcessingState state) => _emit(state);

  void _emit(ProcessingState state) {
    _state = state;
    _event = PlaybackEvent(
      processingState: state,
      updatePosition: positionValue,
      duration: reportedDuration,
    );
    _processing.add(state);
    _events.add(_event);
  }

  Future<void> close() async {
    await Future.wait([
      _events.close(),
      _processing.close(),
      _positions.close(),
      _durations.close(),
      _buffered.close(),
    ]);
  }
}

const songA = Song(
  id: 'a',
  title: 'A',
  hashes: AudioHashes(standard: 'a', high: 'a-high'),
);
const songB = Song(
  id: 'b',
  title: 'B',
  hashes: AudioHashes(standard: 'b', high: 'b-high'),
);

const songC = Song(
  id: 'c',
  title: 'C',
  hashes: AudioHashes(standard: 'c'),
);
const songD = Song(
  id: 'd',
  title: 'D',
  hashes: AudioHashes(standard: 'd'),
);

class _QueueSource implements PlaybackQueueSource {
  final pages = <int, PlaybackQueuePage>{};
  final requestedPages = <int>[];
  int get calls => requestedPages.length;
  bool failure = false;
  Completer<PlaybackQueuePage>? gate;
  @override
  Future<PlaybackQueuePage> loadPage(PlaybackQueueLoadRequest request) async {
    requestedPages.add(request.page);
    if (failure) throw StateError('offline');
    if (gate case final pending?) return pending.future;
    if (pages[request.page] case final page?) return page;
    return PlaybackQueuePage(
      page: request.page,
      pageSize: request.songs.length,
      songs: const [
        Song(
          id: 'c',
          title: 'C',
          hashes: AudioHashes(standard: 'c'),
        ),
      ],
      hasMore: false,
    );
  }
}

class _FakeDownloads extends Fake implements DownloadManager {
  Song? lastSong;
  int? lastId;
  int released = 0;
  bool missing = false;

  @override
  Future<LocalDownload?> localSource(
    Song song, {
    AudioQuality? quality,
    int? id,
  }) async {
    lastSong = song;
    lastId = id;
    if (missing) return null;
    return LocalDownload(
      File('${Directory.systemTemp.path}/offline-${song.id}.wav'),
      id == 42 ? AudioQuality.high : AudioQuality.standard,
      () => released++,
    );
  }
}
