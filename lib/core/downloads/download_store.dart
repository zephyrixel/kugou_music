import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';

class DownloadStore {
  const DownloadStore(this.db);
  final AppDatabase db;

  Future<int> enqueue(
    int owner,
    String title,
    Iterable<Song> songs,
    AudioQuality quality, {
    required bool allowLower,
  }) => db.transaction(() async {
    final group = await db
        .into(db.downloadGroups)
        .insert(
          DownloadGroupsCompanion.insert(
            owner: owner,
            title: title,
            createdAt: db.now(),
          ),
        );
    final added = <int>{};
    for (final song in songs) {
      // Standard has no lower tier; a policy toggle cannot create a new
      // physical task here. Keep the existing row if it predates normalization.
      final fallback = allowLower && quality != AudioQuality.values.first;
      final resource = downloadVersion(song, quality, fallback);
      final candidates =
          await (db.select(db.audioDownloads)
                ..where(
                  (row) =>
                      row.owner.equals(owner) &
                      row.songId.equals(song.id) &
                      row.state.equals(DownloadState.removing.name).not(),
                )
                ..orderBy([(row) => OrderingTerm.desc(row.id)]))
              .get();
      final requestedHash = downloadHash(song, quality);
      final previous =
          candidates
              .where(
                (row) =>
                    row.status == DownloadState.ready &&
                    row.quality == quality &&
                    requestedHash != null &&
                    downloadHash(row.song, quality) == requestedHash,
              )
              .firstOrNull ??
          candidates
              .where(
                (row) =>
                    row.preferred == quality &&
                    row.resourceVersion == resource &&
                    (row.allowLower == fallback ||
                        quality == AudioQuality.values.first),
              )
              .firstOrNull;
      final id =
          previous?.id ??
          await db
              .into(db.audioDownloads)
              .insert(
                AudioDownloadsCompanion.insert(
                  owner: owner,
                  songId: song.id,
                  songData: jsonEncode(SongCodec.encode(song)),
                  requestedQuality: quality.name,
                  allowLower: fallback,
                  resourceVersion: resource,
                  state: DownloadState.queued.name,
                  createdAt: db.now(),
                ),
              );
      if (previous?.status == DownloadState.failed) {
        await updateJob(
          owner,
          id,
          AudioDownloadsCompanion(
            state: Value(DownloadState.queued.name),
            problem: const Value(null),
          ),
        );
      }
      if (added.add(id)) {
        await db
            .into(db.downloadMembers)
            .insert(
              DownloadMembersCompanion.insert(
                groupId: group,
                downloadId: id,
                position: added.length - 1,
              ),
            );
      }
    }
    return group;
  });

  Future<AudioDownload?> job(int owner, int id) =>
      _job(owner, id).getSingleOrNull();

  SimpleSelectStatement<$AudioDownloadsTable, AudioDownload> _job(
    int owner,
    int id,
  ) =>
      db.select(db.audioDownloads)
        ..where((row) => row.owner.equals(owner) & row.id.equals(id));

  Future<int> updateJob(
    int owner,
    int id,
    AudioDownloadsCompanion update, {
    Set<DownloadState>? only,
  }) =>
      (db.update(db.audioDownloads)..where(
            (row) =>
                row.owner.equals(owner) &
                row.id.equals(id) &
                (only == null
                    ? const Constant(true)
                    : row.state.isIn(only.map((value) => value.name))),
          ))
          .write(update);

  Future<List<AudioDownload>> jobs(int owner) =>
      (db.select(db.audioDownloads)
            ..where((row) => row.owner.equals(owner))
            ..orderBy([(row) => OrderingTerm.asc(row.id)]))
          .get();

  Future<List<AudioDownload>> runnable(int owner, int limit) async {
    final r = db.audioDownloads;
    final rows = await db
        .customSelect(
          'SELECT d.* FROM audio_downloads d'
          ' WHERE d.owner = ? AND d.state = ? AND EXISTS ('
          ' SELECT 1 FROM download_members m JOIN download_groups g'
          ' ON m.group_id = g.id WHERE m.download_id = d.id'
          ' AND g.owner = d.owner AND g.paused = 0)'
          ' ORDER BY d.priority DESC, d.id LIMIT ?',
          variables: [
            Variable(owner),
            Variable(DownloadState.queued.name),
            Variable(limit),
          ],
          readsFrom: {r, db.downloadGroups, db.downloadMembers},
        )
        .get();
    return rows.map((row) => r.map(row.data)).toList();
  }

  Future<bool> _hasMembership(int owner, int id) async {
    final result = await db
        .customSelect(
          'SELECT 1 FROM download_members m JOIN download_groups g'
          ' ON m.group_id = g.id WHERE g.owner = ? AND m.download_id = ? LIMIT 1',
          variables: [Variable(owner), Variable(id)],
        )
        .getSingleOrNull();
    return result != null;
  }

  Future<bool> activeMembership(int owner, int id) async {
    final result = await db
        .customSelect(
          'SELECT 1 FROM download_members m JOIN download_groups g'
          ' ON m.group_id = g.id'
          ' WHERE g.owner = ? AND m.download_id = ? AND g.paused = 0 LIMIT 1',
          variables: [Variable(owner), Variable(id)],
        )
        .getSingleOrNull();
    return result != null;
  }

  Future<List<AudioDownload>> forSong(int owner, String id) =>
      (db.select(db.audioDownloads)..where(
            (row) =>
                row.owner.equals(owner) &
                row.songId.equals(id) &
                row.state.equals(DownloadState.ready.name),
          ))
          .get();

  Stream<DownloadView> watch(int owner) => db
      .customSelect(
        'SELECT 1',
        readsFrom: {db.audioDownloads, db.downloadGroups, db.downloadMembers},
      )
      .watch()
      .asyncMap((_) => view(owner));

  Future<DownloadView> view(int owner) => db.transaction(() async {
    final rows = await jobs(owner);
    final byId = {for (final row in rows) row.id: row};
    final groups =
        await (db.select(db.downloadGroups)
              ..where((row) => row.owner.equals(owner))
              ..orderBy([(row) => OrderingTerm.desc(row.id)]))
            .get();
    final members = <int, List<AudioDownload>>{};
    if (groups.isNotEmpty) {
      final entries = await db
          .customSelect(
            'SELECT m.* FROM download_members m JOIN download_groups g'
            ' ON m.group_id = g.id WHERE g.owner = ? ORDER BY m.group_id, m.position',
            variables: [Variable(owner)],
            readsFrom: {db.downloadGroups, db.downloadMembers},
          )
          .get();
      for (final entry in entries) {
        final row = db.downloadMembers.map(entry.data);
        final job = byId[row.downloadId];
        if (job != null) (members[row.groupId] ??= []).add(job);
      }
    }
    return (
      jobs: rows,
      groups: [
        for (final group in groups)
          (group: group, jobs: members[group.id] ?? const <AudioDownload>[]),
      ],
    );
  });

  Future<List<int>> setGroupPaused(int owner, int group, bool paused) =>
      db.transaction(() async {
        final changed =
            await (db.update(db.downloadGroups)..where(
                  (row) => row.owner.equals(owner) & row.id.equals(group),
                ))
                .write(DownloadGroupsCompanion(paused: Value(paused)));
        return changed == 0 ? <int>[] : groupJobs(owner, group);
      });

  Future<List<int>> groupJobs(int owner, int group) async {
    final rows = await db
        .customSelect(
          'SELECT m.download_id FROM download_members m JOIN download_groups g'
          ' ON m.group_id = g.id WHERE g.owner = ? AND g.id = ?',
          variables: [Variable(owner), Variable(group)],
        )
        .get();
    return rows.map((row) => row.read<int>('download_id')).toList();
  }

  Future<bool> claim(int owner, int id) => db.transaction(() async {
    if (!await activeMembership(owner, id)) return false;
    return await _returnOrClaim(
          owner,
          id,
          DownloadState.queued,
          DownloadState.transferring,
        ) !=
        0;
  });

  Future<int> returnClaim(int owner, int id) => _returnOrClaim(
    owner,
    id,
    DownloadState.transferring,
    DownloadState.queued,
  );

  Future<bool> returnInactiveClaim(int owner, int id) =>
      db.transaction(() async {
        if (await activeMembership(owner, id)) return false;
        return await returnClaim(owner, id) != 0;
      });

  Future<int> _returnOrClaim(
    int owner,
    int id,
    DownloadState from,
    DownloadState to,
  ) => updateJob(
    owner,
    id,
    AudioDownloadsCompanion(state: Value(to.name)),
    only: {from},
  );

  /// A tombstone keeps its file id but no longer reserves the resource key.
  Future<bool> markRemoving(int owner, int id) => db.transaction(() async {
    final row = await job(owner, id);
    if (row == null) return false;
    if (row.status != DownloadState.removing) await _tombstone(owner, id);
    return true;
  });

  Future<void> _tombstone(int owner, int id) => updateJob(
    owner,
    id,
    AudioDownloadsCompanion(
      state: Value(DownloadState.removing.name),
      resourceVersion: Value('removing:$id'),
      problem: const Value(null),
    ),
  );

  // Repair the previous two-step detach and cleanup implementations. An
  // unreferenced ready file is intentionally kept for offline playback.
  Future<void> repairOrphanedJobs(int owner) => db.customUpdate(
    'UPDATE audio_downloads SET state = ?,'
    " resource_version = 'removing:' || id, problem = NULL"
    ' WHERE owner = ? AND state <> ? AND ('
    " resource_version = 'removing:' || id OR (state <> ? AND NOT EXISTS ("
    ' SELECT 1 FROM download_members m JOIN download_groups g'
    ' ON m.group_id = g.id WHERE m.download_id = audio_downloads.id'
    ' AND g.owner = audio_downloads.owner)))',
    variables: [
      Variable(DownloadState.removing.name),
      Variable(owner),
      Variable(DownloadState.removing.name),
      Variable(DownloadState.ready.name),
    ],
    updates: {db.audioDownloads},
  );

  Future<void> _tombstoneIfOrphaned(int owner, int id) async {
    final row = await job(owner, id);
    if (row == null ||
        row.status == DownloadState.ready ||
        row.status == DownloadState.removing ||
        await _hasMembership(owner, id)) {
      return;
    }
    await _tombstone(owner, id);
  }

  Future<bool> detachMember(int owner, int group, int id) =>
      db.transaction(() async {
        if (!await _ownsGroup(owner, group)) return false;
        final changed =
            await (db.delete(db.downloadMembers)..where(
                  (row) =>
                      row.groupId.equals(group) & row.downloadId.equals(id),
                ))
                .go();
        if (changed == 0) return false;
        if ((await groupJobs(owner, group)).isEmpty) {
          await _deleteGroup(owner, group);
        }
        await _tombstoneIfOrphaned(owner, id);
        return true;
      });

  Future<bool> _ownsGroup(int owner, int group) async =>
      await (db.select(db.downloadGroups)
            ..where((row) => row.owner.equals(owner) & row.id.equals(group)))
          .getSingleOrNull() !=
      null;

  Future<int> _deleteGroup(int owner, int group) => (db.delete(
    db.downloadGroups,
  )..where((row) => row.owner.equals(owner) & row.id.equals(group))).go();

  /// Coalesces jobs only after the individual's request has resolved to the
  /// exact same known song hash and actual quality. The existing file keeps
  /// its id; each group's request remains independently removable.
  Future<bool> moveToReady(int owner, int from, int ready) =>
      db.transaction(() async {
        if (from == ready ||
            (await job(owner, from))?.status != DownloadState.transferring ||
            (await job(owner, ready))?.status != DownloadState.ready) {
          return false;
        }
        final members = await (db.select(
          db.downloadMembers,
        )..where((row) => row.downloadId.equals(from))).get();
        for (final member in members) {
          await db
              .into(db.downloadMembers)
              .insert(
                member.toCompanion(false).copyWith(downloadId: Value(ready)),
                mode: InsertMode.insertOrIgnore,
              );
        }
        await (db.delete(
          db.downloadMembers,
        )..where((row) => row.downloadId.equals(from))).go();
        await _tombstone(owner, from);
        return true;
      });

  Future<List<int>> detachGroup(int owner, int group) =>
      db.transaction(() async {
        if (!await _ownsGroup(owner, group)) return <int>[];
        final candidates = await groupJobs(owner, group);
        await (db.delete(
          db.downloadMembers,
        )..where((row) => row.groupId.equals(group))).go();
        await _deleteGroup(owner, group);
        for (final id in candidates) {
          await _tombstoneIfOrphaned(owner, id);
        }
        return candidates;
      });

  Future<void> delete(int owner, int id) => db.transaction(() async {
    if (await job(owner, id) == null) return;
    await (db.delete(
      db.downloadMembers,
    )..where((row) => row.downloadId.equals(id))).go();
    await (db.delete(
      db.audioDownloads,
    )..where((row) => row.owner.equals(owner) & row.id.equals(id))).go();
  });
}
