import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/pagination.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/native/music_sdk_models.dart';

/// Thin cloud I/O for the library (pull + mutations). No outbox / retries.
class LibraryRemote {
  LibraryRemote(this._sdk);

  static const pageSize = 100;
  static const historyLimit = 100;

  final LibrarySdk _sdk;

  Future<List<Playlist>> fetchAllPlaylists() async {
    final result = <Playlist>[];
    final known = <String>{};
    var page = 1;
    while (true) {
      final response = await _sdk.cloudPlaylists(
        page: page,
        pageSize: pageSize,
      );
      if (response.items.isEmpty) break;
      final before = result.length;
      for (final item in response.items) {
        final playlist = _withLocalId(item);
        final id = playlist.localId!;
        if (known.add(id)) result.add(playlist);
      }
      if (result.length == before ||
          !canLoadNextPage(
            loadedItemCount: result.length,
            lastPageItemCount: response.items.length,
            pageSize: response.pageSize,
            total: response.total,
            page: page,
          )) {
        break;
      }
      page += 1;
    }
    return result;
  }

  /// Single page of playlist tracks (newest-first when gid path is used).
  Future<SearchPage> fetchTracksPage(
    Playlist playlist, {
    required int page,
    int pageSize = LibraryRemote.pageSize,
  }) => _sdk.playlistTracks(playlist, page: page, pageSize: pageSize);

  /// Cloud history is oldest→newest. Walk every cursor with bounded storage.
  Future<List<HistoryEntry>> fetchHistory() async {
    final entries = <String, HistoryEntry>{};
    String? cursor;
    final cursors = <String>{};
    while (true) {
      final response = await _sdk.cloudHistory(cursor: cursor);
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
      if (!response.hasMore ||
          next == null ||
          next.isEmpty ||
          !cursors.add(next)) {
        break;
      }
      cursor = next;
    }
    final result = entries.values.toList()
      ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return result.take(historyLimit).toList(growable: false);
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

    const maxPages = 200;
    var loaded = 0;
    var expectedPageSize = 0;
    int? expectedTotal;
    int? match;
    final seenFileIds = <int>{};
    final seenPages = <String>{};

    for (var page = 1; page <= maxPages; page++) {
      if (!isCurrent()) throw const StaleSessionException();
      final response = await _sdk.playlistTracksByListId(
        listId,
        page: page,
        pageSize: pageSize,
      );
      if (!isCurrent()) throw const StaleSessionException();

      final size = response.pageSize;
      final total = response.total;
      final items = response.songs;
      if (response.page != page ||
          size <= 0 ||
          size > pageSize ||
          (expectedPageSize != 0 && expectedPageSize != size) ||
          items.length > size ||
          (total != null &&
              (total < 0 ||
                  (expectedTotal != null && expectedTotal != total)))) {
        throw const MusicSdkException('歌单分页已变化，无法确认要移除的歌曲，请刷新后重试');
      }
      expectedPageSize = size;
      expectedTotal ??= total;
      loaded += items.length;
      final knownTotal = expectedTotal;
      if (knownTotal != null &&
          (loaded > knownTotal ||
              (items.length < size && loaded < knownTotal))) {
        throw const MusicSdkException('歌单分页不完整，无法确认要移除的歌曲，请刷新后重试');
      }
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
      if (items.length < size || loaded == knownTotal) return match;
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
