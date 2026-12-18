import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_remote.dart';
import 'package:kgmusic/core/library/library_repository.dart';
import 'package:kgmusic/core/library/library_store.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/native/music_sdk_models.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/player/playback_queue_sources.dart';
import 'package:kgmusic/features/playlists/library_playlist_pager.dart';

void main() {
  late AppDatabase database;
  late LibraryStore store;
  late _FakeMusicSdk sdk;
  late LibraryRepository library;
  late DateTime now;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    store = LibraryStore(database);
    sdk = _FakeMusicSdk();
    now = DateTime.now();
    library = LibraryRepository(store, LibraryRemote(sdk), now: () => now);
  });

  tearDown(() async {
    await library.dispose();
    await database.close();
  });

  test('closed playlist views release their Drift subscriptions', () async {
    const opened = 40;
    var released = 0;
    final allReleased = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        libraryPlaylistWindowProvider.overrideWith((ref, id) async* {
          try {
            yield* library.watchPlaylistWindow(id);
          } finally {
            released++;
            if (released == opened) allReleased.complete();
          }
        }),
      ],
    );
    addTearDown(container.dispose);
    for (var index = 0; index < opened; index++) {
      final provider = libraryPlaylistWindowProvider('remote:$index');
      final subscription = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      subscription.close();
      await container.pump();
    }
    await allReleased.future.timeout(const Duration(seconds: 5));
    expect(released, opened);
  });

  test(
    'two quick favorite toggles serialize and restore the final count',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      await library.ensureFavoriteIndex();
      final gate = Completer<void>();
      sdk.addGate = gate;
      sdk.addStarted = Completer<void>();
      final first = library.toggleFavorite(localSong);
      await sdk.addStarted!.future;
      final second = library.toggleFavorite(localSong);
      gate.complete();
      await Future.wait([first, second]);
      expect(await store.watchFavoriteSongs().first, isEmpty);
      expect((await store.favoritePlaylist())!.count, 0);
      expect(sdk.calls, ['add:2:${localSong.id}', 'remove:2:900']);
    },
  );

  test(
    'a queued unlike keeps its intent when the earlier like fails',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      await library.ensureFavoriteIndex();
      sdk.addGate = Completer<void>();
      sdk.addStarted = Completer<void>();
      final first = expectLater(
        library.setFavorite(localSong, liked: true),
        throwsStateError,
      );
      await sdk.addStarted!.future;
      final second = library.setFavorite(localSong, liked: false);
      sdk.addGate!.completeError(StateError('offline'));
      await first;
      await second;
      expect(await store.watchFavoriteSongs().first, isEmpty);
      expect((await store.favoritePlaylist())!.count, 0);
    },
  );

  test(
    'a failed mutation after logout cannot restore the old library',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      await library.ensureFavoriteIndex();
      sdk.addGate = Completer<void>();
      sdk.addStarted = Completer<void>();
      final mutation = expectLater(
        library.toggleFavorite(localSong),
        throwsStateError,
      );
      await sdk.addStarted!.future;
      await library.deactivate();
      sdk.addGate!.completeError(StateError('offline'));
      await mutation;
      expect(await store.watchFavoriteSongs().first, isEmpty);
      expect(await store.watchPlaylists().first, isEmpty);
    },
  );

  test(
    'sync metadata cannot delete a playlist created while the pull was pending',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      sdk.historyGate = Completer<void>();
      sdk.historyStarted = Completer<void>();
      final sync = library.syncNow();
      await sdk.historyStarted!.future;
      final localId = await library.createPlaylist('New', private: false);
      sdk.historyGate!.complete();
      await sync;
      await library.syncNow();
      expect((await store.playlist(localId))?.name, 'New');
    },
  );

  test(
    'library sync updates the singleton instead of inserting extra state rows',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      await library.syncNow();
      expect(
        await database.select(database.librarySyncStates).get(),
        hasLength(1),
      );
    },
  );

  test(
    'removal resolves the target playlist fileId instead of using input context',
    () async {
      sdk.playlists = const [_favoritePlaylist, _customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      await store.replacePlaylistTracksAtomic('remote:4', const [
        Song(
          id: 'remote-1',
          title: 'Target',
          mixSongId: 420,
          hashes: AudioHashes(standard: 'hash-remote'),
        ),
      ], remoteTotalCount: 1);
      await library.removeSong(
        'remote:4',
        const Song(
          id: 'remote-1',
          title: 'Other playlist',
          mixSongId: 420,
          fileId: 999,
          hashes: AudioHashes(standard: 'hash-remote'),
        ),
      );
      expect(sdk.calls, contains('remove:4:420'));
      expect(sdk.calls, isNot(contains('remove:4:999')));
    },
  );

  group('safe removal without a stored fileId', () {
    const target = Song(
      id: 'mix:420',
      title: 'Target',
      mixSongId: 420,
      hashes: AudioHashes(standard: 'shared-audio-hash'),
    );
    const otherEntry = Song(
      id: 'mix:419',
      title: 'Other mix with the same audio',
      mixSongId: 419,
      fileId: 419,
      hashes: AudioHashes(standard: 'shared-audio-hash'),
    );
    const correctEntry = Song(
      id: 'mix:420',
      title: 'Target',
      mixSongId: 420,
      fileId: 420,
      hashes: AudioHashes(standard: 'shared-audio-hash'),
    );

    Future<void> seed(Song song, List<Song> remote) async {
      sdk.playlists = [_customPlaylist.copyWith(count: remote.length)];
      sdk.tracksByListId[4] = remote;
      await library.activate(99);
      await store.replacePlaylistTracksAtomic('remote:4', [song]);
    }

    Future<void> expectSafeFailure(Song song) async {
      await expectLater(
        library.removeSong('remote:4', song),
        throwsA(isA<MusicSdkException>()),
      );
      expect(sdk.calls.where((call) => call.startsWith('remove:')), isEmpty);
      final tracks = await store.watchPlaylistTracks('remote:4').first;
      expect(tracks.map((song) => song.id), [song.id]);
    }

    test('scans past an audio alias and deletes only the exact mix', () async {
      sdk.tracksPageSize = 1;
      await seed(target, [otherEntry, correctEntry]);
      await library.removeSong('remote:4', target);

      expect(sdk.trackCalls, ['listid:4:1', 'listid:4:2']);
      expect(sdk.calls, ['remove:4:420']);
    });

    test(
      'a different mix sharing the hash does not authorize deletion',
      () async {
        await seed(target, [otherEntry]);

        await expectSafeFailure(target);
      },
    );

    test('a second entry for the same mix makes deletion ambiguous', () async {
      sdk.tracksPageSize = 1;
      await seed(target, [
        correctEntry,
        const Song(
          id: 'mix:420',
          title: 'Target duplicate',
          mixSongId: 420,
          fileId: 421,
          hashes: AudioHashes(standard: 'shared-audio-hash'),
        ),
      ]);

      await expectSafeFailure(target);
      expect(sdk.trackCalls, ['listid:4:1', 'listid:4:2']);
    });

    test('without a usable mix ID a hash alone never sends a delete', () async {
      const hashOnly = Song(
        id: 'hash:shared-audio-hash',
        title: 'Unidentified mix',
        hashes: AudioHashes(standard: 'shared-audio-hash'),
      );
      await seed(hashOnly, [correctEntry]);

      await expectSafeFailure(hashOnly);
      expect(sdk.trackCalls, isEmpty);
    });

    test(
      'a repeated page does not authorize deletion of the first candidate',
      () async {
        sdk.tracksPageSize = 1;
        sdk.listIdPageOverrides[(4, 2)] = const SearchPage(
          songs: [correctEntry],
          page: 2,
          pageSize: 1,
          total: 3,
        );
        await seed(target, [correctEntry, otherEntry, otherEntry]);

        await expectSafeFailure(target);
        expect(sdk.trackCalls, ['listid:4:1', 'listid:4:2']);
      },
    );

    test(
      'a short response contradicting the total is not enough to delete',
      () async {
        sdk.trackTotalOverride = 2;
        await seed(target, [correctEntry]);

        await expectSafeFailure(target);
      },
    );
  });

  test(
    'an acknowledged add stays visible if persisting its file ID fails',
    () async {
      sdk.playlists = [_customPlaylist.copyWith(count: 0)];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      await database.customStatement('''
        CREATE TRIGGER reject_file_id BEFORE UPDATE OF file_id
        ON stored_playlist_tracks BEGIN
          SELECT RAISE(ABORT, 'cannot persist file ID');
        END
      ''');

      await library.addSong('remote:4', localSong);

      expect(sdk.calls, ['add:4:${localSong.id}']);
      final tracks = await store.watchPlaylistTracks('remote:4').first;
      expect(tracks.single.id, localSong.id);
      expect(tracks.single.fileId, isNull);
      expect((await store.playlist('remote:4'))?.tracksLoaded, isFalse);
    },
  );

  for (final accepted in [true, false]) {
    test(
      'an unconfirmed add reconciles without replay (accepted: $accepted)',
      () async {
        const localId = 'remote:4';
        sdk.playlists = [_customPlaylist.copyWith(count: 0)];
        await library.activate(99);
        await library.refreshPlaylistSnapshot(localId);
        sdk.addOutcomeUnknown = true;

        await expectLater(
          library.addSong(localId, localSong),
          throwsA(isA<PlaylistWriteUnconfirmed>()),
        );
        expect(
          (await store.watchPlaylistTracks(localId).first).single.id,
          localSong.id,
        );
        await expectLater(
          library.addSong(localId, localSong),
          throwsA(isA<PlaylistWriteUnconfirmed>()),
        );
        expect(sdk.calls, ['add:4:${localSong.id}']);

        sdk.addOutcomeUnknown = false;
        sdk.tracksByListId[4] = accepted ? const [localSong] : const [];
        final reconciled = await library.loadPlaylistPage(
          localId,
          page: 1,
          forceRefresh: true,
        );
        expect(
          reconciled.songs.map((song) => song.id),
          accepted ? [localSong.id] : [],
        );
        expect((await store.playlist(localId))?.tracksLoaded, isTrue);
        expect(sdk.calls, ['add:4:${localSong.id}']);

        await library.addSong(localId, localSong);
        expect(sdk.calls, hasLength(accepted ? 1 : 2));
      },
    );
  }

  test('first activation replaces local state with cloud baseline', () async {
    sdk.playlists = const [_favoritePlaylist];
    sdk.tracksByListId[2] = const [remoteSong];
    sdk.historyItems = [
      HistoryEntry(
        song: remoteSong,
        playedAt: DateTime.utc(2026, 7, 15),
        playCount: 4,
      ),
    ];

    await library.activate(99);

    final playlists = await store.watchPlaylists().first;
    expect(playlists.map((item) => item.name), ['我喜欢']);
    await library.ensureFavoriteIndex();
    expect((await store.watchFavoriteSongs().first).single.id, remoteSong.id);
    expect(sdk.trackCalls, ['gid:2:1']);
    await library.syncNow();
    expect(sdk.trackCalls, ['gid:2:1']);
    expect((await store.watchHistory().first).single.playCount, 4);
    expect((await store.syncState)?.userId, 99);
  });

  group('cloud catalog reconciliation requires a complete page walk', () {
    setUp(() async {
      sdk.playlists = const [_favoritePlaylist, _customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      await library.ensureFavoriteIndex();
    });

    Future<void> expectCachedCatalogPreserved() async {
      final previous = (await store.syncState)!.lastSyncedAt;
      await expectLater(library.syncNow(), throwsA(isA<MusicSdkException>()));
      expect(library.status.failed, isTrue);
      expect((await store.syncState)!.lastSyncedAt, previous);
      expect(
        (await store.watchPlaylists().first).map((row) => row.localId),
        containsAll(['remote:2', 'remote:4']),
      );
      expect(
        (await store.watchPlaylistTracks('remote:4').first).map(
          (song) => song.id,
        ),
        [remoteSong.id],
      );
    }

    const invalidWalks = {
      'repeated page': [
        PlaylistPage(
          items: [_favoritePlaylist],
          page: 1,
          pageSize: 1,
          total: 3,
        ),
        PlaylistPage(
          items: [_favoritePlaylist],
          page: 2,
          pageSize: 1,
          total: 3,
        ),
      ],
      'short page contradicting total': [
        PlaylistPage(
          items: [_favoritePlaylist],
          page: 1,
          pageSize: 100,
          total: 2,
        ),
      ],
      'unconfirmed empty directory': [
        PlaylistPage(items: [], page: 1, pageSize: 100),
      ],
    };
    for (final entry in invalidWalks.entries) {
      test('retains local catalog on ${entry.key}', () async {
        for (final page in entry.value) {
          sdk.cloudPageOverrides[page.page] = page;
        }
        await expectCachedCatalogPreserved();
      });
    }

    test('a validated zero total can clear the cached catalog', () async {
      sdk.cloudPageOverrides[1] = const PlaylistPage(
        items: [],
        page: 1,
        pageSize: 100,
        total: 0,
      );
      await library.syncNow();
      expect(library.status.failed, isFalse);
      expect(await store.watchPlaylists().first, isEmpty);
      expect(await store.watchPlaylistTracks('remote:4').first, isEmpty);
    });

    test(
      'a nonempty walk with unknown total confirms the empty last page',
      () async {
        final calls = sdk.cloudPlaylistCalls;
        sdk.cloudPageOverrides
          ..[1] = const PlaylistPage(
            items: [_favoritePlaylist],
            page: 1,
            pageSize: 100,
          )
          ..[2] = const PlaylistPage(items: [], page: 2, pageSize: 100);
        await library.syncNow();
        expect(sdk.cloudPlaylistCalls - calls, 2);
        expect((await store.watchPlaylists().first).map((row) => row.localId), [
          'remote:2',
        ]);
        expect(await store.watchPlaylistTracks('remote:4').first, isEmpty);
      },
    );
  });

  test('playlist creation is cloud-first then add works', () async {
    sdk.playlists = const [_favoritePlaylist];
    sdk.tracksByListId[2] = const [];
    await library.activate(99);

    final localId = await library.createPlaylist('新歌单', private: true);
    expect(localId, 'remote:88');
    expect((await store.playlist(localId))?.listId, 88);
    expect(sdk.calls, ['create:新歌单']);

    await library.addSong(localId, localSong);
    expect(sdk.calls, ['create:新歌单', 'add:88:${localSong.id}']);
    expect(
      (await store.watchPlaylistTracks(localId).first).single.id,
      localSong.id,
    );
  });

  test(
    'account refresh does not reload tracks of an opened playlist',
    () async {
      sdk.playlists = const [_favoritePlaylist, _customPlaylist];
      sdk.tracksByListId[4] = const [localSong];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      expect(_callsForList(sdk, 4), ['gid:4:1']);

      sdk.playlists = const [_favoritePlaylist, _customPlaylistUpdated];
      await library.syncNow();
      expect(_callsForList(sdk, 4), ['gid:4:1']);
      final playlist = await store.playlist('remote:4');
      expect(playlist?.name, '更新后的歌单');
      expect(playlist?.tracksLoaded, isTrue);
      expect(
        (await store.watchPlaylistTracks('remote:4').first).single.id,
        localSong.id,
      );
    },
  );

  test('automatic library sync respects the five minute cooldown', () async {
    sdk.playlists = const [_favoritePlaylist];
    await library.activate(99);
    final firstSyncCalls = sdk.cloudPlaylistCalls;

    await library.syncIfDue();
    expect(sdk.cloudPlaylistCalls, firstSyncCalls);

    now = now.add(const Duration(minutes: 6));
    await library.syncIfDue();
    expect(sdk.cloudPlaylistCalls, greaterThan(firstSyncCalls));
  });

  test(
    'cached activation does not wait for a stale background refresh',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      now = now.add(const Duration(minutes: 6));

      final gate = Completer<void>();
      final started = Completer<void>();
      sdk.nextCloudPlaylistsGate = gate;
      sdk.nextCloudPlaylistsStarted = started;

      final activation = library.activate(99);
      await started.future;
      await activation.timeout(const Duration(milliseconds: 100));
      expect((await store.watchPlaylists().first).single.name, '我喜欢');

      gate.complete();
      await library.syncNow();
    },
  );

  test('complete snapshot refresh swaps into Drift atomically', () async {
    sdk.playlists = const [_favoritePlaylist, _customPlaylist];
    sdk.tracksByListId[4] = [
      for (var i = 0; i < 5; i++)
        Song(
          id: 'p-$i',
          title: 'P$i',
          mixSongId: 700 + i,
          hashes: AudioHashes(standard: 'p$i'),
        ),
    ];
    sdk.tracksPageSize = 2;
    await library.activate(99);

    final progressive = <int>[];
    final sub = store.watchPlaylistTracks('remote:4').listen((songs) {
      progressive.add(songs.length);
    });

    await library.refreshPlaylistSnapshot('remote:4');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(_callsForList(sdk, 4), ['gid:4:1', 'gid:4:2', 'gid:4:3']);
    expect((await store.watchPlaylistTracks('remote:4').first).length, 5);
    expect((await store.playlist('remote:4'))?.tracksLoaded, isTrue);
    expect(progressive.where((n) => n > 0), everyElement(5));
    expect(progressive.last, 5);
  });

  test('playback queue pages reuse local tracks before network', () async {
    sdk.playlists = const [_favoritePlaylist, _customPlaylist];
    sdk.tracksByListId[4] = [
      for (var i = 0; i < 4; i++)
        Song(
          id: 'queue-$i',
          title: 'Queue$i',
          hashes: AudioHashes(standard: 'queue-hash-$i'),
        ),
    ];
    await library.activate(99);

    final first = await library.loadPlaylistPage(
      'remote:4',
      page: 1,
      pageSize: 2,
    );
    final second = await library.loadPlaylistPage(
      'remote:4',
      page: 1,
      pageSize: 2,
    );

    expect(first.songs.length, 2);
    expect(
      second.songs.map((song) => song.id),
      first.songs.map((song) => song.id),
    );
    expect(_callsForList(sdk, 4), ['gid:4:1']);
  });

  test('failed favorite rolls back local membership', () async {
    sdk.playlists = const [_favoritePlaylist];
    sdk.tracksByListId[2] = const [];
    sdk.addShouldFail = true;
    await library.activate(99);

    await expectLater(
      library.toggleFavorite(localSong),
      throwsA(isA<StateError>()),
    );
    expect(await store.watchFavoriteSongs().first, isEmpty);
  });

  test(
    'background favorite snapshot cannot overwrite a newer local change',
    () async {
      sdk.playlists = [_favoritePlaylist.copyWith(count: 1)];
      sdk.tracksByListId[2] = const [remoteSong];
      await library.activate(99);
      await library.ensureFavoriteIndex();

      final gate = Completer<void>();
      final started = Completer<void>();
      sdk.nextPlaylistTracksGate = gate;
      sdk.nextPlaylistTracksStarted = started;
      final refresh = library.refreshPlaylistSnapshot('remote:2');
      await started.future;

      await library.toggleFavorite(localSong);
      gate.complete();
      await refresh;

      final favorites = await store.watchFavoriteSongs().first;
      expect(favorites.map((song) => song.id), contains(localSong.id));
    },
  );

  test(
    'directory commits but missing history cursor preserves freshness and local history',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      sdk.historyItems = [_historyEntry(42, DateTime.utc(2026, 8, 1))];
      await library.activate(99);
      final lastSync = library.status.lastSyncedAt;
      final storedLastSync = (await store.syncState)!.lastSyncedAt;
      now = now.add(const Duration(minutes: 6));
      sdk.historyPages[null] = HistoryPage(
        items: [_historyEntry(43, DateTime.utc(2026, 8, 2))],
        hasMore: true,
      );
      await library.syncNow();
      expect(library.ready, isTrue);
      expect(library.status.failed, isTrue);
      expect(library.status.lastSyncedAt, lastSync);
      final state = (await store.syncState)!;
      expect(state.baselineComplete, isTrue);
      expect(state.lastSyncedAt, storedLastSync);
      expect(state.lastError, isNotNull);
      expect((await store.watchHistory().first).map((e) => e.song.mixSongId), [
        42,
      ]);

      sdk.historyPages[null] = HistoryPage(
        items: [_historyEntry(43, DateTime.utc(2026, 8, 2))],
        hasMore: false,
      );
      await library.syncNow();
      expect(library.status.failed, isFalse);
      expect(library.status.lastSyncedAt, now);
      expect((await store.syncState)!.lastError, isNull);
      expect((await store.watchHistory().first).map((e) => e.song.mixSongId), [
        43,
        42,
      ]);
    },
  );

  test(
    'first catalog baseline does not claim freshness on repeated history cursor',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      sdk.historyPages[null] = const HistoryPage(
        items: [],
        hasMore: true,
        cursor: 'same',
      );
      sdk.historyPages['same'] = const HistoryPage(
        items: [],
        hasMore: true,
        cursor: 'same',
      );

      await library.activate(99);
      expect(library.ready, isTrue);
      expect(library.status.failed, isTrue);
      expect((await store.syncState)!.lastSyncedAt, isNull);
      expect((await store.watchPlaylists().first), isNotEmpty);
    },
  );

  test('history walk keeps newest entries', () async {
    sdk.playlists = const [_favoritePlaylist];
    sdk.historyPages[null] = HistoryPage(
      items: [
        for (var i = 0; i < 3; i++)
          _historyEntry(100 + i, DateTime.utc(2026, 7, 1 + i)),
      ],
      hasMore: true,
      cursor: 'newer',
    );
    sdk.historyPages['newer'] = HistoryPage(
      items: [
        for (var i = 3; i < 6; i++)
          _historyEntry(100 + i, DateTime.utc(2026, 7, 1 + i)),
      ],
      hasMore: false,
    );

    await library.activate(99);
    final history = await store.watchHistory().first;
    expect(history.first.song.mixSongId, 105);
    expect(history.last.song.mixSongId, 100);
  });

  test(
    'history walks past 100 old entries and retains the newest 100',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      sdk.historyPages[null] = HistoryPage(
        items: [
          for (var i = 0; i < 100; i++)
            _historyEntry(
              i + 1,
              DateTime.utc(2026, 1, 1).add(Duration(minutes: i)),
            ),
        ],
        hasMore: true,
        cursor: 'new',
      );
      sdk.historyPages['new'] = HistoryPage(
        items: [_historyEntry(101, DateTime.utc(2026, 2, 1))],
        hasMore: false,
      );
      await library.activate(99);
      final history = await store.watchHistory().first;
      expect(history.length, 100);
      expect(history.first.song.mixSongId, 101);
      expect(history.any((entry) => entry.song.mixSongId == 1), isFalse);
    },
  );

  test(
    'cloud history cannot move a more recent local play backwards',
    () async {
      sdk.playlists = const [_favoritePlaylist];
      await library.activate(99);
      await store.recordPlayed(remoteSong, playedAt: DateTime.utc(2030));
      sdk.historyItems = [
        HistoryEntry(
          song: remoteSong,
          playedAt: DateTime.utc(2026),
          playCount: 0,
        ),
      ];
      await library.syncNow();
      final latest = (await store.watchHistory().first).single;
      expect(latest.playedAt.toUtc(), DateTime.utc(2030));
      expect(latest.playCount, 1);
    },
  );

  test('stale account baseline cannot overwrite the active account', () async {
    sdk.playlists = const [_favoritePlaylist];
    final gate = Completer<void>();
    final started = Completer<void>();
    sdk.nextCloudPlaylistsGate = gate;
    sdk.nextCloudPlaylistsStarted = started;

    final first = library.activate(1);
    await started.future;
    await library.activate(2);
    gate.complete();
    await first;

    expect((await store.syncState)?.userId, 2);
  });

  test('account switch does not reuse a stale playlist track load', () async {
    sdk.playlists = const [_favoritePlaylist, _customPlaylist];
    sdk.tracksByListId[4] = const [remoteSong];
    await library.activate(1);

    final gate = Completer<void>();
    final started = Completer<void>();
    sdk.nextPlaylistTracksGate = gate;
    sdk.nextPlaylistTracksStarted = started;
    final staleLoad = library.refreshPlaylistSnapshot('remote:4');
    await started.future;

    await library.deactivate();
    await library.activate(2);
    await library.refreshPlaylistSnapshot('remote:4');

    expect(_callsForList(sdk, 4), ['gid:4:1', 'gid:4:1']);
    expect(
      (await store.watchPlaylistTracks('remote:4').first).single.id,
      remoteSong.id,
    );

    gate.complete();
    await staleLoad;
    expect((await store.syncState)?.userId, 2);
  });

  test(
    'a pending favorite write does not invalidate another playlist read',
    () async {
      sdk.playlists = const [_favoritePlaylist, _customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      await library.ensureFavoriteIndex();
      final readGate = Completer<void>();
      final readStarted = Completer<void>();
      sdk.nextPlaylistTracksGate = readGate;
      sdk.nextPlaylistTracksStarted = readStarted;
      final read = library.loadPlaylistPage('remote:4', page: 1);
      await readStarted.future;
      final writeGate = Completer<void>();
      sdk.addGate = writeGate;
      sdk.addStarted = Completer<void>();
      final write = library.setFavorite(localSong, liked: true);
      await sdk.addStarted!.future;

      readGate.complete();
      try {
        expect((await read).songs.single.id, remoteSong.id);
      } finally {
        writeGate.complete();
        await write;
      }
    },
  );

  test(
    'a forced refresh does not reuse a read from before a track edit',
    () async {
      sdk.playlists = const [_customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      final priorGate = Completer<void>();
      final priorStarted = Completer<void>();
      sdk.nextPlaylistTracksGate = priorGate;
      sdk.nextPlaylistTracksStarted = priorStarted;
      final oldRead = library.loadPlaylistPage('remote:4', page: 1);
      final rejected = expectLater(oldRead, throwsA(isA<MusicSdkException>()));
      await priorStarted.future;

      await library.addSong('remote:4', localSong);
      sdk.tracksByListId[4] = const [localSong, remoteSong];
      final freshRead = library.loadPlaylistPage(
        'remote:4',
        page: 1,
        forceRefresh: true,
      );
      priorGate.complete();

      await rejected;
      expect((await freshRead).songs.map((song) => song.id), [
        localSong.id,
        remoteSong.id,
      ]);
      expect(_callsForList(sdk, 4), ['gid:4:1', 'gid:4:1']);
      expect(
        (await store.watchPlaylistTracks('remote:4').first).map(
          (song) => song.id,
        ),
        [localSong.id, remoteSong.id],
      );
    },
  );

  test(
    'a rejected refresh keeps cached songs and returns the real error',
    () async {
      sdk.playlists = const [_customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      const networkError = MusicSdkException('offline', retryable: true);
      sdk.trackError = networkError;

      await expectLater(
        library.loadPlaylistPage('remote:4', page: 1, forceRefresh: true),
        throwsA(same(networkError)),
      );
      expect(
        (await store.watchPlaylistTracks('remote:4').first).single.id,
        remoteSong.id,
      );
    },
  );

  test(
    'consecutive windows trim old tails even after metadata invalidation',
    () async {
      final songs = List.generate(
        5,
        (index) => Song(
          id: 's$index',
          title: 'Song $index',
          hashes: const AudioHashes(),
        ),
      );
      sdk.playlists = [_customPlaylist.copyWith(count: 5)];
      sdk.tracksByListId[4] = songs;
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');

      sdk.playlists = [_customPlaylist.copyWith(count: 3)];
      sdk.tracksByListId[4] = songs.take(3).toList();
      await library.syncNow();
      await library.loadPlaylistPage('remote:4', page: 1, pageSize: 2);
      expect((await store.playlist('remote:4'))?.tracksLoaded, isFalse);
      await library.loadPlaylistPage('remote:4', page: 2, pageSize: 2);

      final tracks = await store.watchPlaylistTracks('remote:4').first;
      expect(tracks.map((song) => song.id), ['s0', 's1', 's2']);
      expect((await store.playlist('remote:4'))?.tracksLoaded, isTrue);
    },
  );

  test(
    'refreshing only the first window does not validate the cached tail',
    () async {
      sdk.playlists = [_customPlaylist.copyWith(count: 4)];
      sdk.tracksByListId[4] = List.generate(
        4,
        (index) => Song(
          id: 's$index',
          title: 'Song $index',
          hashes: const AudioHashes(),
        ),
      );
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      sdk.tracksByListId[4] = [
        ...sdk.tracksByListId[4]!.take(2),
        localSong,
        remoteSong,
      ];

      await library.loadPlaylistPage(
        'remote:4',
        page: 1,
        pageSize: 2,
        forceRefresh: true,
      );
      final tail = await library.loadPlaylistPage(
        'remote:4',
        page: 2,
        pageSize: 2,
      );

      expect(tail.songs.map((song) => song.id), [localSong.id, remoteSong.id]);
      expect(_callsForList(sdk, 4).last, 'gid:4:2');
    },
  );

  test(
    'a verified empty playlist removes confirmed local front inserts',
    () async {
      sdk.playlists = [_customPlaylist.copyWith(count: 0)];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      await library.addSong('remote:4', localSong);
      expect(
        (await store.watchPlaylistTracks('remote:4').first).single.id,
        localSong.id,
      );

      final refreshed = await library.loadPlaylistPage(
        'remote:4',
        page: 1,
        forceRefresh: true,
      );

      expect(refreshed.songs, isEmpty);
      expect(await store.watchPlaylistTracks('remote:4').first, isEmpty);
      expect((await store.playlist('remote:4'))?.trackSnapshotCount, 0);
    },
  );

  test(
    'an unconfirmed empty track response retains an existing playlist',
    () async {
      sdk.playlists = const [_customPlaylist];
      sdk.tracksByListId[4] = const [remoteSong];
      await library.activate(99);
      await library.refreshPlaylistSnapshot('remote:4');
      sdk.tracksByListId[4] = const [];
      sdk.omitTrackTotal = true;

      await expectLater(
        library.loadPlaylistPage('remote:4', page: 1, forceRefresh: true),
        throwsA(isA<MusicSdkException>()),
      );

      expect(
        (await store.watchPlaylistTracks('remote:4').first).single.id,
        remoteSong.id,
      );
    },
  );

  test(
    'deleting before the page boundary rechecks the gap before appending',
    () async {
      final songs = List.generate(
        102,
        (index) => Song(
          id: 'mix:${index + 1}',
          title: 'Song $index',
          mixSongId: index + 1,
          fileId: index + 1,
          hashes: const AudioHashes(),
        ),
      );
      sdk.playlists = [_customPlaylist.copyWith(count: songs.length)];
      sdk.tracksByListId[4] = songs;
      await library.activate(99);
      final pager = LibraryPlaylistPager(
        repository: library,
        localId: 'remote:4',
      );
      addTearDown(pager.dispose);
      await pager.loadMore();
      expect(
        (await store.watchPlaylistWindow('remote:4').first).contiguousTracks,
        100,
      );

      await library.removeSong('remote:4', songs.first);
      sdk.tracksByListId[4] = songs.skip(1).toList();
      await pager.loadMore();
      await pager.loadMore();

      expect(pager.error, isNull);
      expect(pager.hasMore, isFalse);
      final contents = await store.watchPlaylistWindow('remote:4').first;
      expect(
        contents.songs.map((song) => song.id),
        songs.skip(1).map((song) => song.id),
      );
      expect(_callsForList(sdk, 4), ['gid:4:1', 'gid:4:1', 'gid:4:2']);
    },
  );

  test(
    'a reopened queue uses the first gap after two cached windows',
    () async {
      final songs = List.generate(
        300,
        (index) => Song(
          id: 's$index',
          title: 'Song $index',
          hashes: const AudioHashes(),
        ),
      );
      sdk.playlists = [_customPlaylist.copyWith(count: songs.length)];
      sdk.tracksByListId[4] = songs;
      await library.activate(99);
      await library.loadPlaylistPage('remote:4', page: 1);
      await library.loadPlaylistPage('remote:4', page: 2);
      // Reopen the repository from the same Drift snapshot, without in-memory
      // knowledge of the pages the prior widget requested.
      await library.dispose();
      library = LibraryRepository(store, LibraryRemote(sdk));
      await library.activate(99);
      final window = await library.watchPlaylistWindow('remote:4').first;
      expect(window.songs, hasLength(200));
      final playlist = (await store.playlist('remote:4'))!;
      final cursor = window.continuation(playlist, 100);
      expect(cursor.nextPage, 3);
      expect(cursor.hasMore, isTrue);

      final next =
          await LibraryPlaylistPlaybackQueueSource(
            repository: library,
            localId: 'remote:4',
          ).loadPage(
            PlaybackQueueLoadRequest(
              page: cursor.nextPage,
              currentIndex: 0,
              songs: window.songs,
              position: Duration.zero,
            ),
          );
      expect(
        next.songs.map((song) => song.id),
        songs.skip(200).map((song) => song.id),
      );
      expect(_callsForList(sdk, 4), ['gid:4:1', 'gid:4:2', 'gid:4:3']);
    },
  );

  test('recordPlayed uploads history when mixSongId present', () async {
    sdk.playlists = const [_favoritePlaylist];
    await library.activate(99);
    await library.recordPlayed(localSong);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(sdk.historyUploads, isNotEmpty);
    expect(sdk.historyUploads.single.mixSongId, localSong.mixSongId);
  });

  test('每日收藏索引以终止页完成，允许失效歌曲导致实际数小于云端 count', () async {
    sdk.playlists = const [
      Playlist(
        listId: 2,
        globalCollectionId: 'gid-fav',
        name: '我喜欢',
        isPrivate: false,
        isMyFavorite: true,
        isDefaultCollect: false,
        count: 3,
      ),
    ];
    sdk.tracksByListId[2] = const [remoteSong, localSong];
    sdk.trackTotalOverride = 3;

    await library.activate(99);
    await library.ensureFavoriteIndex();
    final firstCalls = sdk.trackCalls.length;
    final favorite = await store.favoritePlaylist();

    expect(favorite?.tracksLoaded, isTrue);
    expect(favorite?.count, 3);
    expect(favorite?.trackSnapshotCount, 2);
    expect(favorite?.availableTrackCount, 2);

    await library.ensureFavoriteIndex();
    expect(sdk.trackCalls, hasLength(firstCalls));
  });

  test('直接加载歌单末页不会误标记完整快照', () async {
    sdk.playlists = [_customPlaylist.copyWith(count: 3)];
    sdk.tracksByListId[4] = const [
      remoteSong,
      localSong,
      Song(id: 'third', title: '第三首', hashes: AudioHashes()),
    ];
    sdk.tracksPageSize = 2;

    await library.activate(99);
    await library.loadPlaylistPage('remote:4', page: 2, pageSize: 2);

    expect((await store.playlist('remote:4'))?.tracksLoaded, isFalse);
  });
}

const _favoritePlaylist = Playlist(
  listId: 2,
  globalCollectionId: 'gid-fav',
  name: '我喜欢',
  isPrivate: false,
  isMyFavorite: true,
  isDefaultCollect: false,
  count: 0,
);

const _customPlaylist = Playlist(
  listId: 4,
  globalCollectionId: 'gid-4',
  name: '自建歌单',
  isPrivate: false,
  isMyFavorite: false,
  isDefaultCollect: false,
  count: 1,
);

const _customPlaylistUpdated = Playlist(
  listId: 4,
  globalCollectionId: 'gid-4',
  name: '更新后的歌单',
  isPrivate: false,
  isMyFavorite: false,
  isDefaultCollect: false,
  count: 1,
);

const remoteSong = Song(
  id: 'remote-1',
  title: '云端歌',
  mixSongId: 420,
  fileId: 420,
  hashes: AudioHashes(standard: 'hash-remote'),
);

const localSong = Song(
  id: 'local-1',
  title: '本机歌',
  mixSongId: 840,
  hashes: AudioHashes(standard: 'hash-local'),
);

HistoryEntry _historyEntry(int mixSongId, DateTime playedAt) => HistoryEntry(
  song: Song(
    id: 'h-$mixSongId',
    title: 'H$mixSongId',
    mixSongId: mixSongId,
    hashes: AudioHashes(standard: 'h$mixSongId'),
  ),
  playedAt: playedAt,
  playCount: 1,
);

List<String> _callsForList(_FakeMusicSdk sdk, int listId) => sdk.trackCalls
    .where((call) => call.startsWith('gid:$listId:'))
    .toList(growable: false);

class _FakeMusicSdk implements LibrarySdk {
  List<Playlist> playlists = const [];
  final Map<int, List<Song>> tracksByListId = {};
  List<HistoryEntry> historyItems = const [];
  final Map<String?, HistoryPage> historyPages = {};
  final List<String> calls = [];
  final List<String> trackCalls = [];
  int cloudPlaylistCalls = 0;
  final cloudPageOverrides = <int, PlaylistPage>{};
  final List<HistoryUpload> historyUploads = [];
  bool addShouldFail = false;
  bool addOutcomeUnknown = false;
  Completer<void>? addGate;
  Completer<void>? addStarted;
  Completer<void>? historyGate;
  Completer<void>? historyStarted;

  /// When set, [playlistTracks] slices [tracksByListId] into pages of this size.
  int? tracksPageSize;
  int? trackTotalOverride;
  bool omitTrackTotal = false;
  Object? trackError;
  final listIdPageOverrides = <(int, int), SearchPage>{};
  Completer<void>? nextCloudPlaylistsGate;
  Completer<void>? nextCloudPlaylistsStarted;
  Completer<void>? nextPlaylistTracksGate;
  Completer<void>? nextPlaylistTracksStarted;

  @override
  Future<HistoryPage> cloudHistory({String? cursor}) async {
    if (historyGate != null) {
      if (!historyStarted!.isCompleted) historyStarted!.complete();
      await historyGate!.future;
    }
    if (historyPages.isNotEmpty) {
      return historyPages[cursor] ??
          const HistoryPage(items: [], hasMore: false);
    }
    return HistoryPage(items: historyItems, hasMore: false);
  }

  @override
  Future<void> uploadHistory(List<HistoryUpload> items) async {
    historyUploads.addAll(items);
  }

  @override
  Future<PlaylistPage> cloudPlaylists({int page = 1, int pageSize = 50}) async {
    cloudPlaylistCalls += 1;
    final gate = page == 1 ? nextCloudPlaylistsGate : null;
    if (page == 1) {
      nextCloudPlaylistsGate = null;
      final started = nextCloudPlaylistsStarted;
      nextCloudPlaylistsStarted = null;
      started?.complete();
    }
    if (gate != null) await gate.future;
    final override = cloudPageOverrides[page];
    if (override != null) return override;
    final items = page == 1 ? List<Playlist>.of(playlists) : const <Playlist>[];
    return PlaylistPage(
      items: items,
      page: page,
      pageSize: pageSize,
      total: items.length,
    );
  }

  @override
  Future<SearchPage> playlistTracks(
    Playlist playlist, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final listId = playlist.listId;
    trackCalls.add('gid:${listId ?? playlist.globalCollectionId}:$page');
    if (trackError case final error?) throw error;
    final response = _pageTracks(listId, page: page, pageSize: pageSize);
    final gate = nextPlaylistTracksGate;
    if (gate != null) {
      nextPlaylistTracksGate = null;
      final started = nextPlaylistTracksStarted;
      nextPlaylistTracksStarted = null;
      started?.complete();
      await gate.future;
    }
    return response;
  }

  @override
  Future<SearchPage> playlistTracksByListId(
    int listId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    trackCalls.add('listid:$listId:$page');
    return listIdPageOverrides[(listId, page)] ??
        _pageTracks(listId, page: page, pageSize: pageSize);
  }

  SearchPage _pageTracks(
    int? listId, {
    required int page,
    required int pageSize,
  }) {
    final all = listId == null
        ? const <Song>[]
        : (tracksByListId[listId] ?? const <Song>[]);
    final size = tracksPageSize ?? pageSize;
    final start = (page - 1) * size;
    if (start >= all.length) {
      return SearchPage(
        songs: const [],
        page: page,
        pageSize: size,
        total: omitTrackTotal ? null : trackTotalOverride ?? all.length,
      );
    }
    final end = (start + size).clamp(0, all.length);
    return SearchPage(
      songs: all.sublist(start, end),
      page: page,
      pageSize: size,
      total: omitTrackTotal ? null : trackTotalOverride ?? all.length,
    );
  }

  @override
  Future<PlaylistMutation> createPlaylist(
    String name, {
    required bool private,
  }) async {
    calls.add('create:$name');
    playlists = [
      ...playlists,
      Playlist(
        name: name,
        isPrivate: private,
        isMyFavorite: false,
        isDefaultCollect: false,
        listId: 88,
        globalCollectionId: 'gid-88',
      ),
    ];
    return const PlaylistMutation(listId: 88, globalCollectionId: 'gid-88');
  }

  @override
  Future<PlaylistMutation> collectPlaylist(PlaylistSearchHit playlist) async {
    calls.add('collect:${playlist.globalCollectionId}');
    return PlaylistMutation(
      listId: 5000,
      globalCollectionId: playlist.globalCollectionId,
    );
  }

  @override
  Future<void> deletePlaylist({
    required int listId,
    required bool collected,
  }) async {
    calls.add('delete:$listId:$collected');
  }

  @override
  Future<void> editPlaylist(PlaylistEditInput input) async {
    calls.add('edit:${input.listId}:${input.name}');
  }

  @override
  Future<PlaylistTracksMutation> addSongToPlaylist(
    int listId,
    Song song,
  ) async {
    if (addGate != null) {
      if (!addStarted!.isCompleted) addStarted!.complete();
      await addGate!.future;
    }
    if (addShouldFail) throw StateError('add failed');
    calls.add('add:$listId:${song.id}');
    if (addOutcomeUnknown) {
      throw const MusicSdkException(
        'connection lost',
        responseUnconfirmed: true,
      );
    }
    return const PlaylistTracksMutation(fileIds: [900]);
  }

  @override
  Future<void> removeSongFromPlaylist(int listId, int fileId) async {
    calls.add('remove:$listId:$fileId');
  }
}
