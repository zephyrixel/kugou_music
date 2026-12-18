import 'dart:async';
import 'package:kgmusic/core/auth/account_session.dart';

import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_remote.dart';
import 'package:kgmusic/core/library/library_store.dart';
import 'package:kgmusic/core/library/playlist_track_loader.dart';
import 'package:kgmusic/core/logging/app_log.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/recommendation/recommendation_reporter.dart';

/// Feature-facing library API: Drift read model + online write-back.
class LibraryRepository {
  LibraryRepository(
    LibraryStore store,
    LibraryRemote remote, {
    RecommendationReporter? recommendationReporter,
    DateTime Function()? now,
    AccountSession? accountSession,
  }) : _store = store,
       _remote = remote,
       _reporter = recommendationReporter,
       _now = now ?? store.database.now,
       _trackLoader = PlaylistTrackLoader(store, remote, now: now),
       _session = accountSession;

  static const syncCooldown = Duration(minutes: 5);

  final LibraryStore _store;
  final LibraryRemote _remote;
  final RecommendationReporter? _reporter;
  final DateTime Function() _now;
  final PlaylistTrackLoader _trackLoader;
  final AccountSession? _session;

  final StreamController<LibrarySyncStatus> _statuses =
      StreamController.broadcast(sync: true);
  LibrarySyncStatus _status = const LibrarySyncStatus.idle();
  int _generation = 0;
  int? _userId;
  int? _accountGeneration;
  int _membershipVersion = 0;
  Future<void>? _running;
  int? _runningGeneration;
  DateTime? _historyRetryAfter;
  Future<bool>? _favoriteIndexLoad;
  bool _disposed = false;
  bool _ready = false;
  int _activeMutations = 0;
  bool _resyncRequested = false;
  final Map<String, Future<void>> _mutations = {};

  bool get ready => _ready && _userId != null && !_disposed;
  DateTime Function() get now => _now;

  Stream<List<Playlist>> watchPlaylists() => _store.watchPlaylists();
  Stream<List<String>> watchPinnedPlaylistIds(int userId) =>
      _store.watchPinnedPlaylistIds(userId);

  Future<void> setPlaylistPinned(
    int userId,
    String localId, {
    required bool pinned,
  }) {
    final generation = _generation;
    bool isCurrent() => ready && _isCurrent(generation, userId);
    return _write(isCurrent, () async {
      if (pinned) {
        final playlist = await _store.playlist(localId);
        if (playlist == null || playlist.isMyFavorite) {
          throw StateError('歌单不存在');
        }
      }
      await _store.setPlaylistPinned(userId, localId, pinned: pinned);
    });
  }

  Stream<List<Song>> watchFavorites() => _store.watchFavoriteSongs();
  Stream<Set<String>> watchFavoriteIds() => _store.watchFavoriteSongIds();
  Stream<List<HistoryEntry>> watchHistory() => _store.watchHistory();
  Stream<LibraryPlaylistWindow> watchPlaylistWindow(String localId) =>
      _store.watchPlaylistWindow(localId);

  Future<int> firstUncoveredPlaylistPage(String localId, int pageSize) async {
    final generation = _generation;
    final userId = _userId;
    if (userId == null) throw const StaleSessionException();
    final prefix = await _store.contiguousTrackCount(localId);
    if (!_isCurrent(generation, userId)) throw const StaleSessionException();
    return _trackLoader.firstUncoveredPage(localId, prefix, pageSize);
  }

  Future<SearchPage> loadPlaylistPage(
    String localId, {
    required int page,
    int pageSize = LibraryRemote.pageSize,
    bool forceRefresh = false,
  }) {
    final generation = _generation;
    final userId = _userId;
    if (userId == null) return Future.error(const StaleSessionException());
    return _trackLoader.page(
      localId,
      page: page,
      pageSize: pageSize,
      forceRefresh: forceRefresh,
      isCurrent: () => _isCurrent(generation, userId),
    );
  }

  Stream<LibrarySyncStatus> get syncStatuses async* {
    yield _status;
    yield* _statuses.stream;
  }

  LibrarySyncStatus get status => _status;

  Future<void> activate(int userId) async {
    _reporter?.activate(userId);
    _favoriteIndexLoad = null;
    _trackLoader.cancelAll();
    final generation = ++_generation;
    _ready = false;
    _activeMutations = 0;
    _mutations.clear();
    _resyncRequested = false;
    _historyRetryAfter = null;
    _userId = userId;
    _accountGeneration = _session?.generation;
    _emit(const LibrarySyncStatus.idle());
    final state = await _store.syncState;
    if (!_isCurrent(generation, userId)) return;
    if (state != null && state.userId != userId) {
      try {
        await _store.clearLibrary(
          checkCurrent: () {
            if (!_isCurrent(generation, userId)) throw _catalogSuperseded;
          },
        );
      } catch (error) {
        if (identical(error, _catalogSuperseded)) return;
        rethrow;
      }
      if (!_isCurrent(generation, userId)) return;
    }
    final needBaseline =
        state?.userId != userId || state?.baselineComplete != true;
    if (needBaseline) {
      await _sync(generation, userId, wipe: true);
      return;
    }
    _ready = true;
    final cachedState = state!;
    _emit(
      LibrarySyncStatus(
        phase: cachedState.lastError == null
            ? LibrarySyncPhase.idle
            : LibrarySyncPhase.failed,
        lastSyncedAt: cachedState.lastSyncedAt,
      ),
    );
    if (cachedState.lastError != null || _syncDue(cachedState.lastSyncedAt)) {
      unawaited(_sync(generation, userId, wipe: false).catchError((_) {}));
    } else {
      _scheduleFavoriteIndex();
    }
  }

  Future<void> deactivate() async {
    final generation = ++_generation;
    _userId = null;
    _ready = false;
    _resyncRequested = false;
    _trackLoader.cancelAll();
    _favoriteIndexLoad = null;
    await _reporter?.deactivate();
    void checkCurrent() {
      if (_disposed || _generation != generation) throw _catalogSuperseded;
    }

    try {
      await _store.clearLibrary(checkCurrent: checkCurrent);
    } catch (error) {
      if (identical(error, _catalogSuperseded)) return;
      rethrow;
    }
    if (!_disposed && _generation == generation) {
      _emit(const LibrarySyncStatus.idle());
    }
  }

  Future<void> syncNow() {
    final userId = _userId;
    if (userId == null) return Future.value();
    return _sync(_generation, userId, wipe: false);
  }

  Future<void> syncIfDue() async {
    final userId = _userId;
    final generation = _generation;
    final retryAfter = _historyRetryAfter;
    if (userId == null || (retryAfter != null && _now().isBefore(retryAfter))) {
      return;
    }
    final state = await _store.syncState;
    if (!_isCurrent(generation, userId)) return;
    if (state?.userId == userId &&
        state?.baselineComplete == true &&
        state?.lastError == null &&
        !_syncDue(state?.lastSyncedAt)) {
      return;
    }
    await _sync(generation, userId, wipe: state?.userId != userId);
  }

  Future<void> _sync(int generation, int userId, {required bool wipe}) {
    // Coalesce only same-generation work. A newer activate must not wait on
    // the previous account's in-flight pull (old work dies on _isCurrent).
    final current = _running;
    if (current != null && _runningGeneration == generation) return current;

    late final Future<void> tracked;
    tracked =
        Future(() async {
          if (!_isCurrent(generation, userId)) return;
          _emit(
            LibrarySyncStatus(
              phase: LibrarySyncPhase.syncing,
              lastSyncedAt: _status.lastSyncedAt,
            ),
          );
          try {
            AppLog.info('开始同步音乐库 wipe=$wipe', target: 'library.sync');
            final version = _membershipVersion;
            final playlists = await _remote.fetchAllPlaylists(
              isCurrent: () => _isCurrent(generation, userId),
            );
            if (!_isCurrent(generation, userId)) return;
            List<HistoryEntry> history = const [];
            String? historyError;
            try {
              history = await _remote.fetchHistory(
                isCurrent: () => _isCurrent(generation, userId),
              );
            } on MusicSdkException catch (error) {
              if (!_isCurrent(generation, userId)) return;
              historyError = error.message;
              AppLog.warn('云播放历史未完成', target: 'library.sync', error: error);
            }
            final changed = await _store.replaceLibrary(
              userId: userId,
              playlists: playlists,
              history: history,
              historyError: historyError,
              wipe: wipe,
              checkCurrent: () {
                if (!_isCurrent(generation, userId)) throw _catalogSuperseded;
                if (version != _membershipVersion || _activeMutations != 0) {
                  _resyncRequested = true;
                  throw _catalogSuperseded;
                }
              },
            );
            if (!_isCurrent(generation, userId)) return;
            for (final localId in changed) {
              _trackLoader.invalidatePlaylistPages(localId);
            }
            _ready = true;
            _historyRetryAfter = historyError == null
                ? null
                : _now().add(syncCooldown);
            _emit(
              LibrarySyncStatus(
                phase: historyError == null
                    ? LibrarySyncPhase.idle
                    : LibrarySyncPhase.failed,
                lastSyncedAt: historyError == null
                    ? _now()
                    : _status.lastSyncedAt,
              ),
            );
            AppLog.info(
              '音乐库目录已提交 playlists=${playlists.length} history=${history.length}',
              target: 'library.sync',
            );
            _scheduleFavoriteIndex();
          } catch (error) {
            if (identical(error, _catalogSuperseded)) return;
            AppLog.warn('音乐库同步失败', target: 'library.sync', error: error);
            if (!_isCurrent(generation, userId)) return;
            await _store.recordSyncFailure(
              userId: userId,
              error: error.toString(),
            );
            if (!_isCurrent(generation, userId)) return;
            _emit(
              LibrarySyncStatus(
                phase: LibrarySyncPhase.failed,
                lastSyncedAt: _status.lastSyncedAt,
              ),
            );
            rethrow;
          }
        }).whenComplete(() {
          if (identical(_running, tracked)) {
            _running = null;
            _runningGeneration = null;
            _resumePendingSync();
          }
        });
    _running = tracked;
    _runningGeneration = generation;
    return tracked;
  }

  Future<void> refreshPlaylistSnapshot(String localId) async {
    final generation = _generation;
    final userId = _userId;
    if (userId == null) return;
    final committed = await _trackLoader.refreshAll(
      localId,
      isCurrent: () => _isCurrent(generation, userId),
    );
    if (committed) {
      final playlist = await _store.playlist(localId);
      if (playlist?.isMyFavorite == true) _reporter?.notifyProfileReady();
    }
  }

  Future<List<Song>> downloadSnapshot(String localId) async {
    final generation = _generation;
    final user = _userId;
    if (user == null) throw const StaleSessionException();
    bool current() => _isCurrent(generation, user);
    final committed = await _trackLoader.refreshAll(
      localId,
      isCurrent: current,
    );
    if (!committed || !current()) throw const StaleSessionException();
    return _store.database.transaction(() async {
      final playlist = await _store.playlist(localId);
      final window = await _store.watchPlaylistWindow(localId).first;
      if (!current() ||
          playlist?.tracksLoaded != true ||
          playlist?.trackSnapshotCount != window.contiguousTracks ||
          window.contiguousTracks != window.songs.length) {
        throw const MusicSdkException('未能取得完整歌单，请刷新后重试');
      }
      return List.unmodifiable(window.songs);
    });
  }

  Future<bool> ensureFavoriteIndex({bool force = false}) {
    final existing = _favoriteIndexLoad;
    if (existing != null) return existing;
    late final Future<bool> tracked;
    tracked = _ensureFavoriteIndex(force: force).whenComplete(() {
      if (identical(_favoriteIndexLoad, tracked)) _favoriteIndexLoad = null;
    });
    _favoriteIndexLoad = tracked;
    return tracked;
  }

  Future<bool> _ensureFavoriteIndex({required bool force}) async {
    final userId = _userId;
    final generation = _generation;
    if (userId == null) return false;
    final favorite = await _store.favoritePlaylist();
    if (!_isCurrent(generation, userId)) return false;
    if (favorite == null) {
      _reporter?.notifyProfileReady();
      return true;
    }
    final localId = favorite.localId!;
    if (_trackLoader.isWriting(localId)) return false;
    if (!force &&
        favorite.tracksLoaded &&
        _sameDay(favorite.fullSnapshotUpdatedAt, _now())) {
      _reporter?.notifyProfileReady();
      return true;
    }

    final committed = await _trackLoader.refreshAll(
      localId,
      isCurrent: () => _isCurrent(generation, userId),
    );
    if (committed && _isCurrent(generation, userId)) {
      _reporter?.notifyProfileReady();
      return true;
    }
    return false;
  }

  void _scheduleFavoriteIndex() {
    unawaited(
      ensureFavoriteIndex().catchError((Object error) {
        AppLog.warn('后台更新“我喜欢”索引失败', target: 'library.favorite', error: error);
        return false;
      }),
    );
  }

  Future<void> toggleFavorite(Song song) => _changeFavorite(song, null);

  /// Preserve the user's requested state even if an earlier queued write rolls back.
  Future<void> setFavorite(Song song, {required bool liked}) =>
      _changeFavorite(song, liked);

  Future<void> _changeFavorite(
    Song song,
    bool? desired,
  ) => _mutate('favorites', (isCurrent) async {
    var favorite = await _store.favoritePlaylist();
    if (favorite?.localId case final id?) {
      _trackLoader.requireConfirmedWrite(id);
    }
    if (favorite != null && !favorite.tracksLoaded) {
      // The operation itself is serialized; index loading must remain able to commit.
      final loaded = await ensureFavoriteIndex(force: true);
      if (!loaded) throw StateError('“我喜欢”索引尚未准备完成');
      favorite = await _store.favoritePlaylist();
    }
    if (favorite?.localId == null || favorite?.listId == null) {
      throw StateError('账号没有可用的“我喜欢”歌单');
    }
    if (!isCurrent()) return;
    final present = await _store.isTrackMember(favorite!.localId!, song.id);
    await _setMembership(
      favorite,
      song,
      present: desired ?? !present,
      isCurrent: isCurrent,
    );
  });

  Future<void> addSong(String playlistLocalId, Song song) =>
      _mutatePlaylist(playlistLocalId, song, true);

  Future<void> removeSong(String playlistLocalId, Song song) =>
      _mutatePlaylist(playlistLocalId, song, false);

  Future<void> _mutatePlaylist(String localId, Song song, bool present) async {
    final generation = _generation;
    final playlist = await _store.playlist(localId);
    if (_generation != generation) throw StateError('账号已切换');
    if (playlist == null) throw StateError('歌单不存在');
    return _mutate(
      playlist.isMyFavorite ? 'favorites' : localId,
      (isCurrent) => _setMembership(
        playlist,
        song,
        present: present,
        isCurrent: isCurrent,
      ),
    );
  }

  Future<void> _setMembership(
    Playlist playlist,
    Song song, {
    required bool present,
    required bool Function() isCurrent,
  }) => _trackLoader.duringWrite(playlist.localId!, () async {
    final localId = playlist.localId!;
    final listId = playlist.listId;
    if (listId == null || !playlist.isWritable) throw StateError('歌单不可修改');
    final snapshot = await _write(
      isCurrent,
      () => _store.setTrackMembershipLocal(localId, song, present: present),
    );
    if (snapshot.wasPresent == present || !isCurrent()) return;
    int? addedFileId;
    var dispatched = false;
    try {
      if (present) {
        dispatched = true;
        final result = await _remote.addSong(listId, song);
        final returned = result.fileIds.singleOrNull;
        if (returned != null && returned > 0) addedFileId = returned;
      } else {
        final storedFileId = snapshot.fileId;
        final fileId = storedFileId != null && storedFileId > 0
            ? storedFileId
            : await _remote.findTrackFileId(listId, song, isCurrent: isCurrent);
        if (!isCurrent()) return;
        if (fileId == null) {
          throw const MusicSdkException('无法在当前歌单确认要移除的歌曲，请刷新后重试');
        }
        dispatched = true;
        await _remote.removeSong(listId, fileId);
      }
    } catch (error) {
      if (dispatched &&
          (error is TimeoutException ||
              (error is MusicSdkException && error.responseUnconfirmed))) {
        if (isCurrent()) {
          _trackLoader.markWriteUnconfirmed(localId);
          await _markPlaylistStale(localId, isCurrent);
        }
        throw const PlaylistWriteUnconfirmed();
      }
      if (isCurrent()) {
        await _write(
          isCurrent,
          () => _store.restoreTrackMembership(
            localId,
            song,
            present: snapshot.wasPresent,
            fileId: snapshot.fileId,
            collectTimeSecs: snapshot.collectTimeSecs,
            position: snapshot.position,
            count: snapshot.previousCount,
            snapshotCount: snapshot.previousSnapshotCount,
          ),
        );
      }
      rethrow;
    }

    // The server acknowledged the edit. A later local failure cannot undo it.
    if (!isCurrent()) return;
    if (present) {
      if (addedFileId == null) {
        await _markPlaylistStale(localId, isCurrent);
      } else {
        try {
          await _write(
            isCurrent,
            () => _store.markTrackFileId(localId, song.id, fileId: addedFileId),
          );
        } catch (error) {
          if (!isCurrent()) return;
          AppLog.warn(
            '云端已添加歌曲，本地曲目标识待校验',
            target: 'library.sync',
            error: error,
          );
          await _markPlaylistStale(localId, isCurrent);
        }
      }
    }
    if (isCurrent()) _reporter?.reportFavoriteChanged(song, liked: present);
  });

  Future<void> _markPlaylistStale(
    String localId,
    bool Function() isCurrent,
  ) async {
    if (!isCurrent()) return;
    _trackLoader.invalidatePlaylistPages(localId);
    try {
      await _write(isCurrent, () => _store.invalidateTrackSnapshot(localId));
    } catch (error) {
      if (isCurrent()) {
        AppLog.warn('本地歌单状态暂时无法更新', target: 'library.sync', error: error);
      }
    }
  }

  /// Cloud-first create so the row always has a remote listId.
  Future<String> createPlaylist(String name, {required bool private}) =>
      _mutate('metadata', (isCurrent) async {
        final mutation = await _remote.createPlaylist(name, private: private);
        final localId = Playlist.localIdForRemote(mutation.listId);
        await _write(
          isCurrent,
          () => _store.upsertPlaylist(
            Playlist(
              localId: localId,
              listId: mutation.listId,
              globalCollectionId: mutation.globalCollectionId,
              name: name,
              isPrivate: private,
              isMyFavorite: false,
              isDefaultCollect: false,
              tracksLoaded: true,
              count: 0,
            ),
          ),
        );
        return localId;
      });

  Future<String> collectPlaylist(PlaylistSearchHit hit) =>
      _mutate('metadata', (isCurrent) async {
        final gid = hit.globalCollectionId;
        if (gid == null || gid.isEmpty) {
          throw ArgumentError.value(gid, 'globalCollectionId', '收藏歌单缺少全局 ID');
        }
        final existing = (await _store.watchPlaylists().first)
            .where((item) => item.globalCollectionId == gid)
            .firstOrNull;
        if (existing?.localId != null) return existing!.localId!;

        if (!isCurrent()) throw StateError('账号已切换');
        final mutation = await _remote.collectPlaylist(hit);
        final localId = Playlist.localIdForRemote(mutation.listId);
        await _write(
          isCurrent,
          () => _store.upsertPlaylist(
            Playlist(
              localId: localId,
              listId: mutation.listId,
              globalCollectionId: mutation.globalCollectionId ?? gid,
              name: hit.name,
              intro: hit.intro,
              artworkUrl: hit.artworkUrl,
              count: hit.songCount ?? 0,
              listType: 1,
              creatorUserId: hit.creatorUserId,
              creatorName: hit.creatorName,
              isPrivate: false,
              isMyFavorite: false,
              isDefaultCollect: false,
              tracksLoaded: false,
              tags: hit.tags,
            ),
          ),
        );
        return localId;
      });

  Future<void> editPlaylist(
    String localId, {
    required String name,
    required String intro,
    required String tags,
    required bool private,
  }) => _mutate(localId, (isCurrent) async {
    final playlist = await _store.playlist(localId);
    if (playlist == null) throw StateError('歌单不存在');
    if (playlist.listId == null) throw StateError('歌单尚未绑定云端 ID');
    if (playlist.isCollected) throw StateError('收藏歌单不可编辑');

    final previous = playlist;
    await _write(
      isCurrent,
      () => _store.updatePlaylistMeta(
        localId,
        name: name,
        intro: intro,
        tags: tags,
        private: private,
      ),
    );
    if (!isCurrent()) return;
    try {
      await _remote.editPlaylist(
        PlaylistEditInput(
          listId: playlist.listId!,
          name: name,
          intro: intro,
          tags: tags,
          private: private,
        ),
      );
    } catch (error) {
      if (isCurrent()) {
        await _write(
          isCurrent,
          () => _store.updatePlaylistMeta(
            localId,
            name: previous.name,
            intro: previous.intro ?? '',
            tags: previous.tags ?? '',
            private: previous.isPrivate,
          ),
        );
      }
      rethrow;
    }
  });

  Future<void> deletePlaylist(String localId) async {
    final userId = _userId;
    if (userId == null) throw const StaleSessionException();
    return _mutate(
      localId,
      (isCurrent) => _trackLoader.duringWrite(localId, () async {
        final playlist = await _store.playlist(localId);
        if (!isCurrent() || playlist == null || playlist.isSystem) return;
        final listId = playlist.listId;
        if (listId != null) {
          await _remote.deletePlaylist(
            listId: listId,
            collected: playlist.isCollected,
          );
        }
        await _write(isCurrent, () async {
          await _store.deletePlaylistLocal(localId);
          await _store.setPlaylistPinned(userId, localId, pinned: false);
        });
      }),
    );
  }

  Future<void> recordPlayed(Song song) async {
    final userId = _userId;
    final generation = _generation;
    if (userId == null) return;
    bool isCurrent() => _isCurrent(generation, userId);
    final entry = await _write(isCurrent, () => _store.recordPlayed(song));
    if (!isCurrent()) return;
    final mixSongId = entry.song.mixSongId;
    if (mixSongId == null) return;
    unawaited(
      _remote
          .uploadHistory([
            HistoryUpload(
              mixSongId: mixSongId,
              playedAt: entry.playedAt,
              playCount: entry.playCount,
            ),
          ])
          .catchError((_) {}),
    );
  }

  Future<T> _write<T>(bool Function() isCurrent, Future<T> Function() write) =>
      _store.database.transaction(() async {
        if (!isCurrent()) throw const StaleSessionException();
        final result = await write();
        if (!isCurrent()) throw const StaleSessionException();
        return result;
      });

  Future<T> _mutate<T>(
    String key,
    Future<T> Function(bool Function()) operation,
  ) {
    final userId = _userId;
    final generation = _generation;
    if (userId == null || !ready) return Future.error(StateError('音乐库尚未准备完成'));
    bool isCurrent() => _isCurrent(generation, userId);
    final previous = _mutations[key] ?? Future<void>.value();
    final result = previous.then((_) async {
      if (!isCurrent()) throw StateError('账号已切换');
      _activeMutations += 1;
      _membershipVersion += 1;
      try {
        return await operation(isCurrent);
      } finally {
        if (_generation == generation) {
          _activeMutations -= 1;
          _membershipVersion += 1;
          _resumePendingSync();
        }
      }
    });
    late final Future<void> tail;
    tail = result
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
          if (identical(_mutations[key], tail)) _mutations.remove(key);
        });
    _mutations[key] = tail;
    return result;
  }

  void _resumePendingSync() {
    if (!_resyncRequested ||
        _activeMutations != 0 ||
        _running != null ||
        !ready) {
      return;
    }
    _resyncRequested = false;
    unawaited(syncNow().catchError((_) {}));
  }

  bool _isCurrent(int generation, int userId) =>
      !_disposed &&
      _generation == generation &&
      _userId == userId &&
      (_session == null ||
          (_session.userId == userId &&
              _accountGeneration != null &&
              _session.isCurrent(_accountGeneration!)));

  bool _syncDue(DateTime? lastSyncedAt) =>
      lastSyncedAt == null || _now().difference(lastSyncedAt) >= syncCooldown;

  void _emit(LibrarySyncStatus value) {
    if (_disposed) return;
    _status = value;
    _statuses.add(value);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _trackLoader.cancelAll();
    _generation += 1;
    _userId = null;
    await _statuses.close();
  }
}

const _catalogSuperseded = MusicSdkException('音乐库已变化，请重试同步');

bool _sameDay(DateTime? left, DateTime right) =>
    left != null &&
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;
