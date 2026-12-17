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
      final resource = downloadVersion(song, quality, allowLower);
      var previous =
          await (db.select(db.audioDownloads)..where(
                (row) =>
                    row.owner.equals(owner) &
                    row.songId.equals(song.id) &
                    row.resourceVersion.equals(resource) &
                    row.requestedQuality.equals(quality.name) &
                    row.allowLower.equals(allowLower),
              ))
              .getSingleOrNull();
      final requestedHash = quality.hashFor(song)?.trim().toLowerCase();
      if (previous == null &&
          requestedHash != null &&
          requestedHash.isNotEmpty) {
        previous = (await forSong(owner, song.id))
            .where(
              (row) =>
                  row.quality == quality &&
                  quality.hashFor(row.song)?.trim().toLowerCase() ==
                      requestedHash,
            )
            .lastOrNull;
      }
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
                  allowLower: allowLower,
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

  Future<bool> hasMembership(int owner, int id) async {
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

  Future<List<int>> removeGroup(int owner, int group) =>
      db.transaction(() async {
        final candidates = await groupJobs(owner, group);
        final found =
            await (db.select(db.downloadGroups)..where(
                  (row) => row.owner.equals(owner) & row.id.equals(group),
                ))
                .getSingleOrNull();
        if (found == null) return <int>[];
        await (db.delete(
          db.downloadMembers,
        )..where((row) => row.groupId.equals(group))).go();
        await (db.delete(
          db.downloadGroups,
        )..where((row) => row.owner.equals(owner) & row.id.equals(group))).go();
        final orphans = <int>[];
        for (final id in candidates) {
          final first = await db
              .customSelect(
                'SELECT 1 FROM download_members WHERE download_id = ? LIMIT 1',
                variables: [Variable(id)],
              )
              .getSingleOrNull();
          if (first == null) orphans.add(id);
        }
        return orphans;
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
