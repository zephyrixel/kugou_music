import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/native/music_sdk_models.dart';

/// Thin cloud I/O for the library (pull + mutations). No outbox / retries.
class LibraryRemote {
  LibraryRemote(this._sdk);

  static const pageSize = 100;
  static const historyLimit = 100;
  static const _maxScanPages = 200;

  final LibrarySdk _sdk;

  /// The caller reconciles absent playlists by deleting local rows. Never
  /// return a partial walk as a successful cloud snapshot.
  Future<List<Playlist>> fetchAllPlaylists({
    required bool Function() isCurrent,
  }) async {
    final result = <Playlist>[];
    final known = <String>{};
    final walk = _PlaylistPageWalk(
      requestedSize: pageSize,
      requireEmptyPageIfTotalUnknown: true,
    );
    for (var page = 1; page <= _maxScanPages; page++) {
      if (!isCurrent()) throw const StaleSessionException();
      final response = await _sdk.cloudPlaylists(
        page: page,
        pageSize: pageSize,
      );
      if (!isCurrent()) throw const StaleSessionException();
      final complete = walk.observe(
        requestedPage: page,
        page: response.page,
        pageSize: response.pageSize,
        itemCount: response.items.length,
        total: response.total,
      );
      for (final item in response.items) {
        final playlist = _withLocalId(item);
        if (!known.add(playlist.localId!)) {
          throw const MusicSdkException('云歌单分页重复，已保留本地歌单，请重试同步');
        }
        result.add(playlist);
      }
      if (complete) {
        if (result.isEmpty && walk.total != 0) {
          throw const MusicSdkException('云端未确认空列表，已保留本地歌单，请重试同步');
        }
        return result;
      }
    }
    throw const MusicSdkException('云歌单分页未完成，已保留本地歌单，请重试同步');
  }

  /// Single page of playlist tracks (newest-first when gid path is used).
  Future<SearchPage> fetchTracksPage(
    Playlist playlist, {
    required int page,
    int pageSize = LibraryRemote.pageSize,
  }) => _sdk.playlistTracks(playlist, page: page, pageSize: pageSize);

  /// Cloud history is oldest→newest. Walk every cursor with bounded storage.
  Future<List<HistoryEntry>> fetchHistory({
    required bool Function() isCurrent,
  }) async {
    final entries = <String, HistoryEntry>{};
    String? cursor;
    final cursors = <String>{};
    for (var page = 0; page < _maxScanPages; page++) {
      if (!isCurrent()) throw const StaleSessionException();
      final response = await _sdk.cloudHistory(cursor: cursor);
      if (!isCurrent()) throw const StaleSessionException();
      for (final item in response.items) {
        final current = entries[item.song.id];
        if (current == null || item.playedAt.isAfter(current.playedAt)) {
          entries[item.song.id] = item;
        }
      }
      if (entries.length > historyLimit) {
        final newest = entries.values.toList()
          ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
        entries
          ..clear()
          ..addEntries(
            newest
                .take(historyLimit)
                .map((entry) => MapEntry(entry.song.id, entry)),
          );
      }
      final next = response.cursor;
      if (!response.hasMore) {
        final result = entries.values.toList()
          ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
        return result.take(historyLimit).toList(growable: false);
      }
      if (next == null || next.isEmpty || !cursors.add(next)) break;
      cursor = next;
    }
    throw const MusicSdkException('云播放历史分页未完成，已保留本地记录');
  }

  Future<PlaylistMutation> createPlaylist(
    String name, {
    required bool private,
  }) => _sdk.createPlaylist(name, private: private);

  Future<PlaylistMutation> collectPlaylist(PlaylistSearchHit hit) =>
      _sdk.collectPlaylist(hit);

  Future<void> editPlaylist(PlaylistEditInput input) =>
      _sdk.editPlaylist(input);

  Future<void> deletePlaylist({required int listId, required bool collected}) =>
      _sdk.deletePlaylist(listId: listId, collected: collected);

  Future<PlaylistTracksMutation> addSong(int listId, Song song) =>
      _sdk.addSongToPlaylist(listId, song);

  Future<void> removeSong(int listId, int fileId) =>
      _sdk.removeSongFromPlaylist(listId, fileId);

  /// Resolve a single playlist entry. A shared audio hash does not identify
  /// which entry to remove, and one mix ID may occur in multiple entries.
  Future<int?> findTrackFileId(
    int listId,
    Song target, {
    required bool Function() isCurrent,
  }) async {
    final mixId = target.mixSongId;
    if (mixId == null || mixId <= 0) return null;

    final walk = _PlaylistPageWalk(requestedSize: pageSize);
    int? match;
    final seenFileIds = <int>{};
    final seenPages = <String>{};

    for (var page = 1; page <= _maxScanPages; page++) {
      if (!isCurrent()) throw const StaleSessionException();
      final response = await _sdk.playlistTracksByListId(
        listId,
        page: page,
        pageSize: pageSize,
      );
      if (!isCurrent()) throw const StaleSessionException();

      final items = response.songs;
      final complete = walk.observe(
        requestedPage: page,
        page: response.page,
        pageSize: response.pageSize,
        itemCount: items.length,
        total: response.total,
      );
      if (items.isNotEmpty &&
          !seenPages.add(
            items.map((song) => song.fileId ?? song.id).join(','),
          )) {
        throw const MusicSdkException('歌单分页重复，无法确认要移除的歌曲，请刷新后重试');
      }

      for (final song in items) {
        final fileId = song.fileId;
        final validFileId = fileId != null && fileId > 0;
        if (validFileId && !seenFileIds.add(fileId)) {
          throw const MusicSdkException('歌单曲目已变化，无法确认要移除的歌曲，请刷新后重试');
        }
        if (song.mixSongId != mixId) continue;
        if (!validFileId || match != null) {
          throw const MusicSdkException('无法在当前歌单唯一确认要移除的歌曲，请刷新后重试');
        }
        match = fileId;
      }
      if (complete) return match;
    }
    throw const MusicSdkException('歌单范围过大，无法确认要移除的歌曲，请刷新后重试');
  }

  Future<void> uploadHistory(List<HistoryUpload> items) =>
      _sdk.uploadHistory(items);

  static Playlist _withLocalId(Playlist remote) {
    if (remote.listId != null) {
      return remote.copyWith(
        localId: Playlist.localIdForRemote(remote.listId!),
      );
    }
    // Collected cloud rows without listId yet (rare mid-sync edge).
    if (remote.globalCollectionId != null) {
      return remote.copyWith(
        localId: Playlist.localIdForCollected(remote.globalCollectionId!),
      );
    }
    throw StateError('云端歌单缺少 listId 与 globalCollectionId');
  }
}

/// Sequence evidence for destructive playlist reads. Ordinary browsing can
/// still show partial, stale or overlapping pages.
class _PlaylistPageWalk {
  _PlaylistPageWalk({
    required this.requestedSize,
    this.requireEmptyPageIfTotalUnknown = false,
  });

  final int requestedSize;
  final bool requireEmptyPageIfTotalUnknown;
  int? total;
  int? _effectiveSize;
  int _loaded = 0;
  bool _sawShortPage = false;

  bool observe({
    required int requestedPage,
    required int page,
    required int pageSize,
    required int itemCount,
    required int? total,
  }) {
    if (page != requestedPage ||
        pageSize <= 0 ||
        pageSize > requestedSize ||
        (_effectiveSize != null && _effectiveSize != pageSize) ||
        itemCount > pageSize ||
        (_sawShortPage && itemCount != 0) ||
        (total != null &&
            (total < 0 || (this.total != null && this.total != total)))) {
      throw const MusicSdkException('云歌单分页不一致，已停止操作，请刷新后重试');
    }
    _effectiveSize ??= pageSize;
    this.total ??= total;
    _loaded += itemCount;
    _sawShortPage = itemCount < pageSize;
    final expected = this.total;
    if (expected != null) {
      if (_loaded > expected || (_sawShortPage && _loaded < expected)) {
        throw const MusicSdkException('云歌单分页未完成，已停止操作，请刷新后重试');
      }
      return _loaded == expected;
    }
    return requireEmptyPageIfTotalUnknown ? itemCount == 0 : _sawShortPage;
  }
}
