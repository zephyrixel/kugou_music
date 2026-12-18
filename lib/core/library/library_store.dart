import 'package:drift/drift.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';

/// Drift-backed read model for the local music library (no outbox).
class LibraryStore {
  const LibraryStore(this.database);

  final AppDatabase database;

  /// System lists pin to the top, then newest-first. `createdAt` is null for
  /// rows written before schema v8, so those fall back to the wire order
  /// (`sortOrder`) at the end instead of floating to the top.
  Stream<List<Playlist>> watchPlaylists() =>
      (database.select(database.storedPlaylists)..orderBy([
            (row) => OrderingTerm.desc(row.isMyFavorite),
            (row) => OrderingTerm.desc(row.isDefaultCollect),
            (row) => OrderingTerm(
              expression: row.createdAt,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            (row) => OrderingTerm.asc(row.sortOrder),
          ]))
          .watch()
          .map((rows) => rows.map(_playlistFromRow).toList(growable: false));

  Stream<List<String>> watchPinnedPlaylistIds(int userId) =>
      (database.select(database.libraryPins)
            ..where((row) => row.userId.equals(userId))
            ..orderBy([(row) => OrderingTerm.asc(row.position)]))
          .watch()
          .map((rows) => rows.map((row) => row.playlistLocalId).toList());

  Future<void> setPlaylistPinned(
    int userId,
    String localId, {
    required bool pinned,
  }) => database.transaction(() async {
    final pins = database.libraryPins;
    if (!pinned) {
      await (database.delete(pins)..where(
            (row) =>
                row.userId.equals(userId) & row.playlistLocalId.equals(localId),
          ))
          .go();
      return;
    }
    final latest =
        await (database.select(pins)
              ..where((row) => row.userId.equals(userId))
              ..orderBy([(row) => OrderingTerm.desc(row.position)])
              ..limit(1))
            .getSingleOrNull();
    await database
        .into(pins)
        .insert(
          LibraryPinsCompanion.insert(
            userId: userId,
            playlistLocalId: localId,
            position: (latest?.position ?? -1) + 1,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  });

  Stream<List<Song>> watchFavoriteSongs() {
    final query = database.select(database.storedPlaylistTracks).join([
      innerJoin(
        database.storedPlaylists,
        database.storedPlaylists.localId.equalsExp(
              database.storedPlaylistTracks.playlistLocalId,
            ) &
            database.storedPlaylists.isMyFavorite.equals(true),
      ),
      innerJoin(
        database.storedSongs,
        database.storedSongs.id.equalsExp(database.storedPlaylistTracks.songId),
      ),
    ])..orderBy([OrderingTerm.asc(database.storedPlaylistTracks.position)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => _songFromRow(
              row.readTable(database.storedSongs),
              fileId: row.readTable(database.storedPlaylistTracks).fileId,
              collectTimeSecs: row
                  .readTable(database.storedPlaylistTracks)
                  .collectTimeSecs,
            ),
          )
          .toList(growable: false),
    );
  }

  /// Id-only projection. Building full [Song] objects here would allocate the
  /// whole favorites list on every heart tap just to discard it.
  Stream<Set<String>> watchFavoriteSongIds() {
    final songId = database.storedPlaylistTracks.songId;
    final query = database.selectOnly(database.storedPlaylistTracks)
      ..addColumns([songId])
      ..join([
        innerJoin(
          database.storedPlaylists,
          database.storedPlaylists.localId.equalsExp(
                database.storedPlaylistTracks.playlistLocalId,
              ) &
              database.storedPlaylists.isMyFavorite.equals(true),
          useColumns: false,
        ),
      ]);
    return query.watch().map(
      (rows) => rows.map((row) => row.read(songId)!).toSet(),
    );
  }

  Stream<List<HistoryEntry>> watchHistory() =>
      (database.select(database.storedSongs)
            ..where((row) => row.lastPlayedAt.isNotNull())
            ..orderBy([(row) => OrderingTerm.desc(row.lastPlayedAt)])
            ..limit(100))
          .watch()
          .map(
            (rows) => rows
                .map(
                  (row) => HistoryEntry(
                    song: _songFromRow(row),
                    playedAt: row.lastPlayedAt!,
                    playCount: row.playCount,
                  ),
                )
                .toList(growable: false),
          );

  Stream<List<Song>> watchPlaylistTracks(String localId) =>
      watchPlaylistWindow(localId).map((window) => window.songs);

  Stream<LibraryPlaylistWindow> watchPlaylistWindow(String localId) {
    final query =
        database.select(database.storedPlaylistTracks).join([
            innerJoin(
              database.storedSongs,
              database.storedSongs.id.equalsExp(
                database.storedPlaylistTracks.songId,
              ),
            ),
          ])
          ..where(database.storedPlaylistTracks.playlistLocalId.equals(localId))
          ..orderBy([OrderingTerm.asc(database.storedPlaylistTracks.position)]);
    return query.watch().map((rows) {
      final entries = database.storedPlaylistTracks;
      return LibraryPlaylistWindow(
        [
          for (final row in rows)
            _songFromRow(
              row.readTable(database.storedSongs),
              fileId: row.readTable(entries).fileId,
              collectTimeSecs: row.readTable(entries).collectTimeSecs,
            ),
        ],
        contiguousTracks: _contiguousPrefix(
          rows.map((row) => row.readTable(entries).position),
        ),
      );
    });
  }

  Future<List<Song>> playlistTracksPage(
    String localId, {
    required int page,
    required int pageSize,
    bool completeSnapshot = false,
  }) async {
    final offset = (page - 1) * pageSize;
    final query =
        database.select(database.storedPlaylistTracks).join([
            innerJoin(
              database.storedSongs,
              database.storedSongs.id.equalsExp(
                database.storedPlaylistTracks.songId,
              ),
            ),
          ])
          ..where(database.storedPlaylistTracks.playlistLocalId.equals(localId))
          ..orderBy([OrderingTerm.asc(database.storedPlaylistTracks.position)])
          ..limit(pageSize, offset: offset);
    if (!completeSnapshot) {
      // Sparse remote pages have absolute positions. OFFSET would turn a cached
      // third page into page one when preceding pages have not been loaded.
      query
        ..where(
          database.storedPlaylistTracks.position.isBiggerOrEqualValue(offset) &
              database.storedPlaylistTracks.position.isSmallerThanValue(
                offset + pageSize,
              ),
        )
        ..limit(pageSize);
    }
    final rows = await query.get();
    return rows
        .map(
          (row) => _songFromRow(
            row.readTable(database.storedSongs),
            fileId: row.readTable(database.storedPlaylistTracks).fileId,
            collectTimeSecs: row
                .readTable(database.storedPlaylistTracks)
                .collectTimeSecs,
          ),
        )
        .toList(growable: false);
  }

  Future<LibrarySyncState?> get syncState => (database.select(
    database.librarySyncStates,
  )..where((row) => row.singletonId.equals(1))).getSingleOrNull();

  Future<Playlist?> playlist(String localId) async {
    final row = await playlistRow(localId);
    return row == null ? null : _playlistFromRow(row);
  }

  Future<StoredPlaylist?> playlistRow(String localId) => (database.select(
    database.storedPlaylists,
  )..where((item) => item.localId.equals(localId))).getSingleOrNull();

  Future<Playlist?> favoritePlaylist() async {
    final row = await (database.select(
      database.storedPlaylists,
    )..where((item) => item.isMyFavorite.equals(true))).getSingleOrNull();
    return row == null ? null : _playlistFromRow(row);
  }

  Future<bool> isTrackMember(String playlistLocalId, String songId) async {
    final row =
        await (database.select(database.storedPlaylistTracks)..where(
              (item) =>
                  item.playlistLocalId.equals(playlistLocalId) &
                  item.songId.equals(songId),
            ))
            .getSingleOrNull();
    return row != null;
  }

  Future<void> clearLibrary({void Function()? checkCurrent}) =>
      database.transaction(() async {
        checkCurrent?.call();
        await _clearLibrary();
        checkCurrent?.call();
      });

  Future<void> _clearLibrary() async {
    await database.delete(database.storedPlaylistTracks).go();
    await database.delete(database.storedPlaylists).go();
    await database.delete(database.storedSongs).go();
    await database.delete(database.librarySyncStates).go();
  }

  /// Merge cloud metadata and history without discarding cached track pages.
  Future<Set<String>> replaceLibrary({
    required int userId,
    required List<Playlist> playlists,
    required List<HistoryEntry> history,
    String? historyError,
    bool wipe = false,
    void Function()? checkCurrent,
  }) => database.transaction(() async {
    checkCurrent?.call();
    if (wipe) await _clearLibrary();
    final previous = {
      for (final row in await database.select(database.storedPlaylists).get())
        row.localId: row,
    };
    final remoteIds = playlists.map((playlist) => playlist.localId!).toSet();
    final removed = previous.keys.toSet().difference(remoteIds);
    final changed = {...removed};

    for (var index = 0; index < playlists.length; index++) {
      final playlist = playlists[index];
      final localId = playlist.localId!;
      final old = previous[localId];
      final contentMayHaveChanged =
          old != null &&
          (old.count != playlist.count ||
              old.globalCollectionId != playlist.globalCollectionId ||
              (old.updatedAt != null &&
                  playlist.updatedAt != null &&
                  old.updatedAt != playlist.updatedAt));
      if (contentMayHaveChanged) changed.add(localId);
      await database
          .into(database.storedPlaylists)
          .insertOnConflictUpdate(
            _playlistCompanion(
              playlist.copyWith(
                tracksLoaded: old?.tracksLoaded ?? false,
                trackSnapshotCount: old?.trackSnapshotCount,
                tracksUpdatedAt: old?.tracksUpdatedAt,
                fullSnapshotUpdatedAt: old?.fullSnapshotUpdatedAt,
              ),
              sortOrder: index,
              tracksLoaded: contentMayHaveChanged ? false : old?.tracksLoaded,
              tracksUpdatedAt: old?.tracksUpdatedAt,
              clearTracksUpdatedAt: contentMayHaveChanged,
              fullSnapshotUpdatedAt: old?.fullSnapshotUpdatedAt,
              clearFullSnapshotUpdatedAt: contentMayHaveChanged,
              // Keep the local stamp when the cloud omits create_time, so a
              // list created on this device does not fall back to wire order.
              createdAt: playlist.createdAt ?? old?.createdAt,
            ),
          );
    }

    for (final removedId in removed) {
      await setPlaylistPinned(userId, removedId, pinned: false);
      await (database.delete(
        database.storedPlaylistTracks,
      )..where((track) => track.playlistLocalId.equals(removedId))).go();
      await (database.delete(
        database.storedPlaylists,
      )..where((playlist) => playlist.localId.equals(removedId))).go();
    }

    for (final entry in history) {
      await _upsertSong(
        entry.song,
        lastPlayedAt: entry.playedAt,
        playCount: entry.playCount,
      );
    }

    await database
        .into(database.librarySyncStates)
        .insertOnConflictUpdate(
          LibrarySyncStatesCompanion.insert(
            singletonId: const Value(1),
            userId: userId,
            baselineComplete: const Value(true),
            lastSyncedAt: historyError == null
                ? Value(database.now())
                : const Value.absent(),
            lastError: Value(historyError),
          ),
        );
    checkCurrent?.call();
    return changed;
  });

  Future<void> recordSyncFailure({
    required int userId,
    required String error,
  }) =>
      (database.update(database.librarySyncStates)..where(
            (row) => row.singletonId.equals(1) & row.userId.equals(userId),
          ))
          .write(LibrarySyncStatesCompanion(lastError: Value(error)));

  /// Replace one remote page while preserving cached pages outside its range.
  Future<void> replacePlaylistTrackPage(
    String localId,
    List<Song> songs, {
    required int startPosition,
    required int pageSize,
    int? totalCount,
    int? terminalPosition,
    bool completeCoverage = false,
  }) => database.transaction(() async {
    final endPosition = startPosition + pageSize;
    await (database.delete(database.storedPlaylistTracks)..where(
          (row) =>
              row.playlistLocalId.equals(localId) &
              row.position.isBiggerOrEqualValue(startPosition) &
              row.position.isSmallerThanValue(endPosition),
        ))
        .go();
    for (var index = 0; index < songs.length; index++) {
      final song = songs[index];
      await _upsertSong(song);
      await database
          .into(database.storedPlaylistTracks)
          .insertOnConflictUpdate(
            StoredPlaylistTracksCompanion.insert(
              playlistLocalId: localId,
              songId: song.id,
              fileId: Value(song.fileId),
              collectTimeSecs: Value(song.collectTimeSecs),
              position: Value(startPosition + index),
            ),
          );
    }
    final end = terminalPosition;
    if (end != null) {
      await (database.delete(database.storedPlaylistTracks)..where(
            (row) =>
                row.playlistLocalId.equals(localId) &
                row.position.isBiggerOrEqualValue(end),
          ))
          .go();
    }
    final complete =
        end != null &&
        completeCoverage &&
        await contiguousTrackCount(localId, includeLocalChanges: false) >= end;
    if (complete) {
      // Confirmed cloud coverage replaces local front inserts that did not
      // appear in this version. In-flight writes cannot commit this snapshot.
      await (database.delete(database.storedPlaylistTracks)..where(
            (row) =>
                row.playlistLocalId.equals(localId) &
                row.position.isSmallerThanValue(0),
          ))
          .go();
    }
    final now = database.now();
    await (database.update(
      database.storedPlaylists,
    )..where((row) => row.localId.equals(localId))).write(
      StoredPlaylistsCompanion(
        count: totalCount == null ? const Value.absent() : Value(totalCount),
        tracksLoaded: Value(complete),
        trackSnapshotCount: Value(complete ? end : null),
        tracksUpdatedAt: Value(now),
        fullSnapshotUpdatedAt: Value(complete ? now : null),
      ),
    );
  });

  /// Absolute cached wire positions, not the number of visible rows.
  Future<int> contiguousTrackCount(
    String localId, {
    bool includeLocalChanges = true,
  }) async {
    final table = database.storedPlaylistTracks;
    final positions =
        await (database.selectOnly(table)
              ..addColumns([table.position])
              ..where(table.playlistLocalId.equals(localId))
              ..orderBy([OrderingTerm.asc(table.position)]))
            .map((row) => row.read(table.position)!)
            .get();
    return _contiguousPrefix(positions, rewindOnLocal: includeLocalChanges);
  }

  /// Swap a complete snapshot in one transaction so watchers never see zero.
  Future<void> replacePlaylistTracksAtomic(
    String localId,
    List<Song> songs, {
    int? remoteTotalCount,
  }) => database.transaction(() async {
    for (final song in songs) {
      await _upsertSong(song);
    }
    await (database.delete(
      database.storedPlaylistTracks,
    )..where((row) => row.playlistLocalId.equals(localId))).go();
    for (var index = 0; index < songs.length; index++) {
      final song = songs[index];
      await database
          .into(database.storedPlaylistTracks)
          .insert(
            StoredPlaylistTracksCompanion.insert(
              playlistLocalId: localId,
              songId: song.id,
              fileId: Value(song.fileId),
              collectTimeSecs: Value(song.collectTimeSecs),
              position: Value(index),
            ),
          );
    }
    await (database.update(
      database.storedPlaylists,
    )..where((row) => row.localId.equals(localId))).write(
      StoredPlaylistsCompanion(
        count: remoteTotalCount == null
            ? const Value.absent()
            : Value(remoteTotalCount),
        tracksLoaded: const Value(true),
        trackSnapshotCount: Value(songs.length),
        tracksUpdatedAt: Value(database.now()),
        fullSnapshotUpdatedAt: Value(database.now()),
      ),
    );
  });

  Future<void> replacePlaylistTracks(String localId, List<Song> songs) =>
      replacePlaylistTracksAtomic(
        localId,
        songs,
        remoteTotalCount: songs.length,
      );

  Future<void> upsertPlaylist(Playlist playlist, {int? sortOrder}) async {
    final existing = await playlistRow(playlist.localId!);
    // A freshly created/collected list must land at the top. Stamp createdAt so
    // the newest-first ordering picks it up, and front-insert sortOrder as the
    // fallback for the pre-v8 rows it is sorted against.
    final createdAt =
        playlist.createdAt ?? existing?.createdAt ?? database.now();
    await database
        .into(database.storedPlaylists)
        .insertOnConflictUpdate(
          _playlistCompanion(
            playlist,
            sortOrder:
                sortOrder ?? existing?.sortOrder ?? await _nextFrontSortOrder(),
            createdAt: createdAt,
          ),
        );
  }

  Future<void> updatePlaylistMeta(
    String localId, {
    required String name,
    required String intro,
    required String tags,
    required bool private,
  }) =>
      (database.update(
        database.storedPlaylists,
      )..where((row) => row.localId.equals(localId))).write(
        StoredPlaylistsCompanion(
          name: Value(name),
          intro: Value(intro),
          tags: Value(tags),
          isPrivate: Value(private),
        ),
      );

  Future<void> deletePlaylistLocal(String localId) =>
      database.transaction(() async {
        await (database.delete(
          database.storedPlaylistTracks,
        )..where((row) => row.playlistLocalId.equals(localId))).go();
        await (database.delete(
          database.storedPlaylists,
        )..where((row) => row.localId.equals(localId))).go();
      });

  /// Optimistic membership change. Returns previous membership for rollback.
  Future<
    ({
      bool wasPresent,
      int? fileId,
      int? collectTimeSecs,
      int previousCount,
      int? previousSnapshotCount,
      int? position,
    })
  >
  setTrackMembershipLocal(
    String playlistLocalId,
    Song song, {
    required bool present,
  }) => database.transaction(() async {
    final playlistRow = await (database.select(
      database.storedPlaylists,
    )..where((row) => row.localId.equals(playlistLocalId))).getSingleOrNull();
    if (playlistRow == null) {
      throw StateError('歌单不存在：$playlistLocalId');
    }
    final existing =
        await (database.select(database.storedPlaylistTracks)..where(
              (row) =>
                  row.playlistLocalId.equals(playlistLocalId) &
                  row.songId.equals(song.id),
            ))
            .getSingleOrNull();
    final wasPresent = existing != null;
    if (wasPresent == present) {
      return (
        wasPresent: wasPresent,
        fileId: existing?.fileId,
        collectTimeSecs: existing?.collectTimeSecs,
        previousCount: playlistRow.count,
        previousSnapshotCount: playlistRow.trackSnapshotCount,
        position: existing?.position,
      );
    }

    if (present) {
      await _upsertSong(song);
      final position = await _nextFrontPosition(playlistLocalId);
      await database
          .into(database.storedPlaylistTracks)
          .insert(
            StoredPlaylistTracksCompanion.insert(
              playlistLocalId: playlistLocalId,
              songId: song.id,
              // fileId belongs to the target playlist, not to the input song.
              fileId: const Value(null),
              collectTimeSecs: Value(
                database.now().millisecondsSinceEpoch ~/ 1000,
              ),
              position: Value(position),
            ),
          );
    } else {
      await (database.delete(database.storedPlaylistTracks)..where(
            (row) =>
                row.playlistLocalId.equals(playlistLocalId) &
                row.songId.equals(song.id),
          ))
          .go();
    }

    final nextCount = present
        ? playlistRow.count + 1
        : (playlistRow.count - 1).clamp(0, 1 << 31);
    final nextSnapshotCount = playlistRow.tracksLoaded
        ? present
              ? (playlistRow.trackSnapshotCount ?? playlistRow.count) + 1
              : ((playlistRow.trackSnapshotCount ?? playlistRow.count) - 1)
                    .clamp(0, 1 << 31)
        : playlistRow.trackSnapshotCount;
    await (database.update(
      database.storedPlaylists,
    )..where((row) => row.localId.equals(playlistLocalId))).write(
      StoredPlaylistsCompanion(
        count: Value(nextCount),
        trackSnapshotCount: Value(nextSnapshotCount),
      ),
    );
    return (
      wasPresent: wasPresent,
      fileId: existing?.fileId,
      collectTimeSecs: existing?.collectTimeSecs,
      previousCount: playlistRow.count,
      previousSnapshotCount: playlistRow.trackSnapshotCount,
      position: existing?.position,
    );
  });

  Future<void> restoreTrackMembership(
    String playlistLocalId,
    Song song, {
    required bool present,
    int? fileId,
    int? collectTimeSecs,
    required int count,
    required int? snapshotCount,
    int? position,
  }) => database.transaction(() async {
    await (database.delete(database.storedPlaylistTracks)..where(
          (row) =>
              row.playlistLocalId.equals(playlistLocalId) &
              row.songId.equals(song.id),
        ))
        .go();
    if (present) {
      await _upsertSong(song);
      final restoredPosition =
          position ?? await _nextFrontPosition(playlistLocalId);
      await database
          .into(database.storedPlaylistTracks)
          .insert(
            StoredPlaylistTracksCompanion.insert(
              playlistLocalId: playlistLocalId,
              songId: song.id,
              fileId: Value(fileId),
              collectTimeSecs: Value(collectTimeSecs ?? song.collectTimeSecs),
              position: Value(restoredPosition),
            ),
          );
    }
    await (database.update(
      database.storedPlaylists,
    )..where((row) => row.localId.equals(playlistLocalId))).write(
      StoredPlaylistsCompanion(
        count: Value(count),
        trackSnapshotCount: Value(snapshotCount),
      ),
    );
  });

  /// Keep the visible songs, but require a cloud read before trusting coverage.
  Future<void> invalidateTrackSnapshot(String localId) =>
      (database.update(
        database.storedPlaylists,
      )..where((row) => row.localId.equals(localId))).write(
        const StoredPlaylistsCompanion(
          tracksLoaded: Value(false),
          tracksUpdatedAt: Value(null),
          fullSnapshotUpdatedAt: Value(null),
        ),
      );

  Future<void> markTrackFileId(
    String playlistLocalId,
    String songId, {
    int? fileId,
  }) =>
      (database.update(database.storedPlaylistTracks)..where(
            (row) =>
                row.playlistLocalId.equals(playlistLocalId) &
                row.songId.equals(songId),
          ))
          .write(StoredPlaylistTracksCompanion(fileId: Value(fileId)));

  Future<HistoryEntry> recordPlayed(Song song, {DateTime? playedAt}) =>
      database.transaction(() async {
        final existing = await (database.select(
          database.storedSongs,
        )..where((row) => row.id.equals(song.id))).getSingleOrNull();
        final count = (existing?.playCount ?? 0) + 1;
        final at = playedAt ?? database.now();
        await _upsertSong(song, lastPlayedAt: at, playCount: count);
        return HistoryEntry(song: song, playedAt: at, playCount: count);
      });

  Future<int> _nextFrontPosition(String playlistLocalId) async {
    final first =
        await (database.select(database.storedPlaylistTracks)
              ..where((row) => row.playlistLocalId.equals(playlistLocalId))
              ..orderBy([(row) => OrderingTerm.asc(row.position)])
              ..limit(1))
            .getSingleOrNull();
    // Remote snapshots use 0..n. Local inserts use decreasing negatives so
    // newest-first stays O(1) without rewriting the whole list.
    return first == null ? 0 : first.position - 1;
  }

  Future<int> _nextFrontSortOrder() async {
    final first =
        await (database.select(database.storedPlaylists)
              ..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])
              ..limit(1))
            .getSingleOrNull();
    // Cloud snapshots use 0..n. Local inserts decrease from there so a new list
    // stays ahead of pre-v8 rows without rewriting the whole table.
    return first == null ? 0 : first.sortOrder - 1;
  }

  Future<void> _upsertSong(
    Song song, {
    DateTime? lastPlayedAt,
    int? playCount,
  }) async {
    final existing = await (database.select(
      database.storedSongs,
    )..where((row) => row.id.equals(song.id))).getSingleOrNull();
    await database
        .into(database.storedSongs)
        .insertOnConflictUpdate(
          StoredSongsCompanion.insert(
            id: song.id,
            title: song.title.isEmpty ? existing?.title ?? '未知歌曲' : song.title,
            artist: Value(song.artist ?? existing?.artist),
            album: Value(song.album ?? existing?.album),
            durationSecs: Value(song.durationSecs ?? existing?.durationSecs),
            artworkUrl: Value(song.artworkUrl ?? existing?.artworkUrl),
            privilege: Value(song.privilege ?? existing?.privilege),
            albumId: Value(song.albumId ?? existing?.albumId),
            mixSongId: Value(song.mixSongId ?? existing?.mixSongId),
            hashStandard: Value(song.hashes.standard ?? existing?.hashStandard),
            hashHigh: Value(song.hashes.high ?? existing?.hashHigh),
            hashFlac: Value(song.hashes.flac ?? existing?.hashFlac),
            hashHiRes: Value(song.hashes.hiRes ?? existing?.hashHiRes),
            hashSuper: Value(song.hashes.superHash ?? existing?.hashSuper),
            lastPlayedAt: Value(
              existing?.lastPlayedAt != null &&
                      (lastPlayedAt == null ||
                          existing!.lastPlayedAt!.isAfter(lastPlayedAt))
                  ? existing!.lastPlayedAt
                  : lastPlayedAt,
            ),
            playCount: Value(
              (playCount ?? 0) > (existing?.playCount ?? 0)
                  ? playCount!
                  : existing?.playCount ?? 0,
            ),
          ),
        );
  }
}

StoredPlaylistsCompanion _playlistCompanion(
  Playlist playlist, {
  int? sortOrder,
  bool? tracksLoaded,
  DateTime? tracksUpdatedAt,
  DateTime? fullSnapshotUpdatedAt,
  bool clearTracksUpdatedAt = false,
  bool clearFullSnapshotUpdatedAt = false,
  DateTime? createdAt,
}) => StoredPlaylistsCompanion.insert(
  localId: playlist.localId!,
  remoteListId: Value(playlist.listId),
  globalCollectionId: Value(playlist.globalCollectionId),
  name: playlist.name,
  intro: Value(playlist.intro),
  artworkUrl: Value(playlist.artworkUrl),
  count: Value(playlist.count),
  listType: Value(playlist.listType),
  creatorUserId: Value(playlist.creatorUserId),
  creatorName: Value(playlist.creatorName),
  isPrivate: Value(playlist.isPrivate),
  isMyFavorite: Value(playlist.isMyFavorite),
  isDefaultCollect: Value(playlist.isDefaultCollect),
  tracksLoaded: Value(tracksLoaded ?? playlist.tracksLoaded),
  trackSnapshotCount: Value(playlist.trackSnapshotCount),
  tracksUpdatedAt: clearTracksUpdatedAt
      ? const Value(null)
      : Value(tracksUpdatedAt ?? playlist.tracksUpdatedAt),
  fullSnapshotUpdatedAt: clearFullSnapshotUpdatedAt
      ? const Value(null)
      : Value(fullSnapshotUpdatedAt ?? playlist.fullSnapshotUpdatedAt),
  tags: Value(playlist.tags),
  sortOrder: Value(sortOrder ?? 0),
  createdAt: Value(createdAt ?? playlist.createdAt),
  updatedAt: Value(playlist.updatedAt),
  remoteSort: Value(playlist.remoteSort),
);

Playlist _playlistFromRow(StoredPlaylist row) => Playlist(
  localId: row.localId,
  listId: row.remoteListId,
  globalCollectionId: row.globalCollectionId,
  name: row.name,
  intro: row.intro,
  artworkUrl: row.artworkUrl,
  count: row.count,
  listType: row.listType,
  creatorUserId: row.creatorUserId,
  creatorName: row.creatorName,
  isPrivate: row.isPrivate,
  isMyFavorite: row.isMyFavorite,
  isDefaultCollect: row.isDefaultCollect,
  tracksLoaded: row.tracksLoaded,
  trackSnapshotCount: row.trackSnapshotCount,
  tracksUpdatedAt: row.tracksUpdatedAt,
  fullSnapshotUpdatedAt: row.fullSnapshotUpdatedAt,
  tags: row.tags,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
  remoteSort: row.remoteSort,
);

Song _songFromRow(StoredSong row, {int? fileId, int? collectTimeSecs}) => Song(
  id: row.id,
  title: row.title,
  artist: row.artist,
  album: row.album,
  durationSecs: row.durationSecs,
  artworkUrl: row.artworkUrl,
  privilege: row.privilege,
  albumId: row.albumId,
  mixSongId: row.mixSongId,
  fileId: fileId,
  collectTimeSecs: collectTimeSecs,
  hashes: AudioHashes(
    standard: row.hashStandard,
    high: row.hashHigh,
    flac: row.hashFlac,
    hiRes: row.hashHiRes,
    superHash: row.hashSuper,
  ),
);

int _contiguousPrefix(Iterable<int> positions, {bool rewindOnLocal = true}) {
  var next = 0;
  for (final position in positions) {
    if (position < 0 && rewindOnLocal) return 0;
    if (position > next) break;
    if (position == next) next++;
  }
  return next;
}
