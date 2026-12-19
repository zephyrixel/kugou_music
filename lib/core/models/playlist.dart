import 'package:kgmusic/core/models/search_emphasis.dart';

/// Library + cloud playlist entity (single domain type).
class Playlist {
  const Playlist({
    required this.name,
    required this.isPrivate,
    required this.isMyFavorite,
    required this.isDefaultCollect,
    this.localId,
    this.listId,
    this.globalCollectionId,
    this.intro,
    this.artworkUrl,
    this.count = 0,
    this.listType,
    this.creatorUserId,
    this.creatorName,
    this.tracksLoaded = false,
    this.trackSnapshotCount,
    this.tracksUpdatedAt,
    this.fullSnapshotUpdatedAt,
    this.tags,
    this.createdAt,
    this.updatedAt,
    this.remoteSort,
  });

  /// Drift primary key when persisted. Null for pure-remote snapshots mid-map.
  final String? localId;
  final int? listId;
  final String? globalCollectionId;
  final String name;
  final String? intro;
  final String? artworkUrl;
  final int count;
  final int? listType;
  final int? creatorUserId;
  final String? creatorName;
  final bool isPrivate;
  final bool isMyFavorite;
  final bool isDefaultCollect;
  final bool tracksLoaded;
  final int? trackSnapshotCount;
  final DateTime? tracksUpdatedAt;
  final DateTime? fullSnapshotUpdatedAt;
  final String? tags;

  /// Cloud creation/edit time. Null for rows written before schema v8 and for
  /// lists the server omits them on.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Upstream display rank; `0` is valid and sits on the newest side.
  final int? remoteSort;

  bool get isCollected => listType == 1;
  bool get isSystem => isMyFavorite || isDefaultCollect;
  bool get isWritable => !isCollected;
  int get availableTrackCount =>
      tracksLoaded ? trackSnapshotCount ?? count : count;

  Playlist copyWith({
    String? localId,
    int? listId,
    String? globalCollectionId,
    String? name,
    String? intro,
    String? artworkUrl,
    int? count,
    int? listType,
    int? creatorUserId,
    String? creatorName,
    bool? isPrivate,
    bool? isMyFavorite,
    bool? isDefaultCollect,
    bool? tracksLoaded,
    int? trackSnapshotCount,
    DateTime? tracksUpdatedAt,
    DateTime? fullSnapshotUpdatedAt,
    String? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? remoteSort,
  }) => Playlist(
    localId: localId ?? this.localId,
    listId: listId ?? this.listId,
    globalCollectionId: globalCollectionId ?? this.globalCollectionId,
    name: name ?? this.name,
    intro: intro ?? this.intro,
    artworkUrl: artworkUrl ?? this.artworkUrl,
    count: count ?? this.count,
    listType: listType ?? this.listType,
    creatorUserId: creatorUserId ?? this.creatorUserId,
    creatorName: creatorName ?? this.creatorName,
    isPrivate: isPrivate ?? this.isPrivate,
    isMyFavorite: isMyFavorite ?? this.isMyFavorite,
    isDefaultCollect: isDefaultCollect ?? this.isDefaultCollect,
    tracksLoaded: tracksLoaded ?? this.tracksLoaded,
    trackSnapshotCount: trackSnapshotCount ?? this.trackSnapshotCount,
    tracksUpdatedAt: tracksUpdatedAt ?? this.tracksUpdatedAt,
    fullSnapshotUpdatedAt: fullSnapshotUpdatedAt ?? this.fullSnapshotUpdatedAt,
    tags: tags ?? this.tags,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    remoteSort: remoteSort ?? this.remoteSort,
  );

  /// Stable local id for a remote-owned list.
  static String localIdForRemote(int listId) => 'remote:$listId';

  /// Stable local id for a collected public list before listId is known.
  static String localIdForCollected(String globalCollectionId) =>
      'collected:$globalCollectionId';
}

class PlaylistPage {
  const PlaylistPage({
    required this.items,
    required this.page,
    required this.pageSize,
    this.total,
  });

  final List<Playlist> items;
  final int page;
  final int pageSize;
  final int? total;
}

class PlaylistSearchHit {
  const PlaylistSearchHit({
    required this.name,
    this.specialId,
    this.globalCollectionId,
    this.intro,
    this.artworkUrl,
    this.songCount,
    this.playCount,
    this.collectCount,
    this.creatorName,
    this.creatorUserId,
    this.tags,
    this.highlights,
  });

  final int? specialId;
  final String? globalCollectionId;
  final String name;
  final String? intro;
  final String? artworkUrl;
  final int? songCount;
  final int? playCount;
  final int? collectCount;
  final String? creatorName;
  final int? creatorUserId;
  final String? tags;
  final SearchRowHighlights? highlights;
}

class PlaylistSearchPage {
  const PlaylistSearchPage({
    required this.items,
    required this.page,
    required this.pageSize,
    this.total,
  });
  final List<PlaylistSearchHit> items;
  final int page;
  final int pageSize;
  final int? total;
}

class PlaylistEditInput {
  const PlaylistEditInput({
    required this.listId,
    this.name,
    this.private,
    this.intro,
    this.tags,
  });
  final int listId;
  final String? name;
  final bool? private;
  final String? intro;
  final String? tags;
}

/// Validated navigation input; generated SDK objects never cross this boundary.
sealed class PlaylistTarget {
  const PlaylistTarget();
  const factory PlaylistTarget.library(Playlist playlist) =
      LibraryPlaylistTarget;
  const factory PlaylistTarget.public(PlaylistSearchHit playlist) =
      PublicPlaylistTarget;

  static PlaylistTarget? parse(Object? value) => switch (value) {
    LibraryPlaylistTarget(:final playlist)
        when playlist.localId?.isNotEmpty == true =>
      value,
    PublicPlaylistTarget(:final playlist)
        when playlist.globalCollectionId?.isNotEmpty == true =>
      value,
    _ => null,
  };
}

final class LibraryPlaylistTarget extends PlaylistTarget {
  const LibraryPlaylistTarget(this.playlist);
  final Playlist playlist;
}

final class PublicPlaylistTarget extends PlaylistTarget {
  const PublicPlaylistTarget(this.playlist);
  final PlaylistSearchHit playlist;
}
