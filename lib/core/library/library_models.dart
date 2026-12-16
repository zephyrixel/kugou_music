import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';

enum LibrarySyncPhase { idle, syncing, failed }

class LibrarySyncStatus {
  const LibrarySyncStatus({required this.phase, this.lastSyncedAt});

  const LibrarySyncStatus.idle()
    : phase = LibrarySyncPhase.idle,
      lastSyncedAt = null;

  final LibrarySyncPhase phase;
  final DateTime? lastSyncedAt;

  bool get syncing => phase == LibrarySyncPhase.syncing;
  bool get failed => phase == LibrarySyncPhase.failed;
}

/// A single Drift projection of visible tracks and the first remote gap.
class LibraryPlaylistWindow {
  const LibraryPlaylistWindow(this.songs, {required this.contiguousTracks});
  const LibraryPlaylistWindow.empty() : songs = const [], contiguousTracks = 0;

  final List<Song> songs;
  final int contiguousTracks;

  ({int nextPage, bool hasMore}) continuation(
    Playlist playlist,
    int pageSize,
  ) => (
    nextPage: contiguousTracks ~/ pageSize + 1,
    hasMore:
        !playlist.tracksLoaded &&
        (playlist.count == 0 || contiguousTracks < playlist.count),
  );
}

/// The edit may have reached the server. Refresh to reconcile; don't replay it.
class PlaylistWriteUnconfirmed implements Exception {
  const PlaylistWriteUnconfirmed();

  String get message => '云端未确认本次修改，请刷新对应歌单核对后再操作';

  @override
  String toString() => message;
}
