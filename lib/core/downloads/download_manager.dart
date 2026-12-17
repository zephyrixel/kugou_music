import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/downloads/download_store.dart';
import 'package:kgmusic/core/downloads/download_transfer.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:path/path.dart' as p;

typedef _Scope = ({int owner, int generation});
typedef _Running = ({DownloadControl control, Future<void> done});

/// One owner of task transitions. Screens and playback never write transfer state.
class DownloadManager {
  DownloadManager({
    required this.store,
    required this.sdk,
    required this.session,
    required this.directory,
    this.transfer = const DownloadTransfer(),
    this.parallelism = 2,
  }) : assert(parallelism > 0);

  final DownloadStore store;
  final PlayerSdk sdk;
  final AccountSession session;
  final Future<Directory> Function() directory;
  final DownloadTransfer transfer;
  final int parallelism;

  final _active = <int, _Running>{};
  final _leases = <int, int>{};
  _Scope? _ready;
  Future<void>? _recovering;
  bool _closed = false;
  Future<void>? _dispatchTask;
  bool _rerun = false;
  bool _networkAllowed = true;
  bool get networkAllowed => _networkAllowed;
  final _network = StreamController<bool>.broadcast(sync: true);
  Stream<bool> get networkChanges => _network.stream;
  final _activity = StreamController<bool>.broadcast(sync: true);
  Stream<bool> get activity => _activity.stream.distinct();

  Future<void> setNetworkAllowed(bool allowed) async {
    if (_closed || allowed == _networkAllowed) return;
    _networkAllowed = allowed;
    _network.add(allowed);
    final owner = _scope?.owner;
    if (!allowed && owner != null) {
      for (final task in _active.entries.toList()) {
        final changed = await store.updateJob(
          owner,
          task.key,
          AudioDownloadsCompanion(state: Value(DownloadState.queued.name)),
          only: {DownloadState.transferring},
        );
        if (changed != 0) task.value.control.cancel();
      }
    }
    _schedule();
  }

  _Scope? get _scope => switch (session.userId) {
    final int owner => (owner: owner, generation: session.generation),
    null => null,
  };

  bool _current(_Scope scope) => !_closed && _scope == scope;

  Future<void> syncSession() async {
    final scope = _scope;
    if (_ready == scope || _closed) return;
    for (final active in _active.values) {
      active.control.cancel();
    }
    _ready = null;
    final previous = _recovering;
    if (previous != null) await previous;
    if (scope == null || !_current(scope) || _ready == scope) return;
    final already = _recovering;
    if (already != null) return already;
    final operation = _recover(scope);
    _recovering = operation;
    try {
      await operation;
      if (_current(scope)) {
        _ready = scope;
        _schedule();
      }
    } finally {
      _recovering = null;
    }
  }

  Stream<DownloadView> watch(int owner) => store.watch(owner);

  Future<int> enqueue(
    String title,
    Iterable<Song> songs, {
    required AudioQuality quality,
    required bool allowLower,
  }) async {
    final scope = _requireScope();
    final snapshot = songs.where((song) => song.id != 'unknown').toList();
    if (snapshot.isEmpty) {
      throw const DownloadFailure(DownloadProblem.unavailable);
    }
    await syncSession();
    _requireCurrent(scope);
    final group = await store.enqueue(
      scope.owner,
      title,
      snapshot,
      quality,
      allowLower: allowLower,
    );
    _schedule();
    return group;
  }

  Future<void> pause(int id) async {
    final owner = _requireScope().owner;
    final changed = await store.updateJob(
      owner,
      id,
      AudioDownloadsCompanion(state: Value(DownloadState.paused.name)),
      only: {DownloadState.queued, DownloadState.transferring},
    );
    if (changed != 0) _active[id]?.control.cancel();
  }

  Future<void> resume(int id) async {
    final owner = _requireScope().owner;
    await _queue(owner, id);
    _schedule();
  }

  Future<void> prioritize(int id) async {
    final owner = _requireScope().owner;
    await store.updateJob(
      owner,
      id,
      const AudioDownloadsCompanion(priority: Value(1)),
    );
    _schedule();
  }

  Future<void> setGroupPaused(int group, bool paused) async {
    final owner = _requireScope().owner;
    final affected = await store.setGroupPaused(owner, group, paused);
    if (paused) {
      for (final id in affected) {
        if (await store.activeMembership(owner, id)) continue;
        final changed = await store.updateJob(
          owner,
          id,
          AudioDownloadsCompanion(state: Value(DownloadState.queued.name)),
          only: {DownloadState.transferring},
        );
        if (changed != 0) _active[id]?.control.cancel();
      }
    }
    _schedule();
  }

  Future<void> retryGroup(int group) async {
    final owner = _requireScope().owner;
    final ids = await store.setGroupPaused(owner, group, false);
    for (final id in ids) {
      await _queue(owner, id, failedOnly: true);
    }
    _schedule();
  }

  Future<void> cancelGroup(int group) async {
    final owner = _requireScope().owner;
    final orphans = await store.removeGroup(owner, group);
    for (final id in orphans) {
      await _remove(owner, id, unfinishedOnly: true);
    }
  }

  Future<void> remove(int id) => _remove(_requireScope().owner, id);

  Future<void> _remove(int owner, int id, {bool unfinishedOnly = false}) async {
    final changed = await store.db.transaction(() async {
      if (unfinishedOnly && await store.hasMembership(owner, id)) return 0;
      return store.updateJob(
        owner,
        id,
        AudioDownloadsCompanion(state: Value(DownloadState.removing.name)),
        only: unfinishedOnly
            ? {
                DownloadState.queued,
                DownloadState.transferring,
                DownloadState.paused,
                DownloadState.failed,
                DownloadState.publishing,
              }
            : null,
      );
    });
    if (changed == 0) return;
    final active = _active[id];
    active?.control.cancel();
    await active?.done;
    if ((_leases[id] ?? 0) == 0) await _purge(owner, id);
    _schedule();
  }

  Future<void> _queue(int owner, int id, {bool failedOnly = false}) =>
      store.updateJob(
        owner,
        id,
        AudioDownloadsCompanion(
          state: Value(DownloadState.queued.name),
          problem: const Value(null),
        ),
        only: {DownloadState.failed, if (!failedOnly) DownloadState.paused},
      );

  Future<void> _purge(int owner, int id) async {
    final job = await store.job(owner, id);
    if (job == null || job.status != DownloadState.removing) return;
    final part = await _part(job);
    if (await part.exists()) await part.delete();
    final file = await _file(job);
    if (file != null && await file.exists()) await file.delete();
    await store.delete(owner, id);
  }

  Future<void> _recover(_Scope scope) async {
    // A previous session can still be releasing a file or closing a socket.
    await Future.wait(_active.values.map((task) => task.done).toList());
    for (final job in await store.jobs(scope.owner)) {
      if (!_current(scope)) return;
      try {
        switch (job.status) {
          case DownloadState.transferring:
            await store.updateJob(
              scope.owner,
              job.id,
              AudioDownloadsCompanion(state: Value(DownloadState.queued.name)),
              only: {DownloadState.transferring},
            );
          case DownloadState.publishing:
            await _recoverPublication(job, scope);
          case DownloadState.removing:
            if ((_leases[job.id] ?? 0) == 0) await _purge(scope.owner, job.id);
          case DownloadState.queued:
          case DownloadState.paused:
          case DownloadState.ready:
          case DownloadState.failed:
            break;
        }
      } on FileSystemException {
        await _fail(job, DownloadProblem.storage, only: {job.status});
      } on DownloadFailure catch (error) {
        await _fail(job, error.problem, only: {job.status});
      }
    }
  }

  Future<void> _recoverPublication(AudioDownload job, _Scope scope) async {
    final target = await _file(job);
    if (target == null) {
      await _fail(job, DownloadProblem.invalidResponse, only: {job.status});
      return;
    }
    final part = await _part(job);
    final candidate = await target.exists() ? target : part;
    if (!await candidate.exists()) {
      await _fail(job, DownloadProblem.missing, only: {job.status});
      return;
    }
    final info = await DownloadTransfer.inspect(candidate);
    if (info.digest != job.digest || info.size != job.totalBytes) {
      await _fail(job, DownloadProblem.invalidResponse, only: {job.status});
      return;
    }
    _requireCurrent(scope);
    if (candidate.path != target.path) await candidate.rename(target.path);
    if (_current(scope)) await _readyFile(job);
  }

  void _schedule() {
    _rerun = true;
    if (_dispatchTask != null || _ready == null || _closed) return;
    final task = _dispatch()
        .catchError((Object _) {
          _rerun = false;
          // Keep persisted jobs recoverable if the database disappears at shutdown.
        })
        .whenComplete(() {
          _dispatchTask = null;
          if (_rerun && _ready != null && !_closed) _schedule();
        });
    _dispatchTask = task;
  }

  Future<void> _dispatch() async {
    while (_rerun && !_closed) {
      _rerun = false;
      final scope = _ready;
      final available = parallelism - _active.length;
      if (scope == null ||
          !_current(scope) ||
          available <= 0 ||
          !_networkAllowed) {
        return;
      }
      final candidates = await store.runnable(
        scope.owner,
        available + _active.length,
      );
      for (final job in candidates) {
        if (!_current(scope) ||
            _active.length >= parallelism ||
            !_networkAllowed) {
          break;
        }
        if (_active.containsKey(job.id)) continue;
        final changed = await store.updateJob(
          scope.owner,
          job.id,
          AudioDownloadsCompanion(
            state: Value(DownloadState.transferring.name),
          ),
          only: {DownloadState.queued},
        );
        if (changed == 0 || !_current(scope)) continue;
        if (!_networkAllowed ||
            !await store.activeMembership(scope.owner, job.id)) {
          await store.updateJob(
            scope.owner,
            job.id,
            AudioDownloadsCompanion(state: Value(DownloadState.queued.name)),
            only: {DownloadState.transferring},
          );
          continue;
        }
        if (!_current(scope) ||
            (await store.job(scope.owner, job.id))?.status !=
                DownloadState.transferring) {
          continue;
        }
        final control = DownloadControl();
        final done = _run(job, scope, control)
            .catchError((Object _) {
              // State persistence is retried during the next session recovery.
            })
            .whenComplete(() {
              _active.remove(job.id);
              if (_active.isEmpty && !_activity.isClosed) _activity.add(false);
              _schedule();
            });
        _active[job.id] = (control: control, done: done);
        if (_active.length == 1 && !_activity.isClosed) _activity.add(true);
      }
    }
  }

  Future<void> _run(
    AudioDownload job,
    _Scope scope,
    DownloadControl control,
  ) async {
    var stage = DownloadState.transferring;
    void check() {
      control.check();
      _requireCurrent(scope);
    }

    try {
      final part = await _part(job);
      for (var attempt = 0; ; attempt++) {
        check();
        final resolution = await sdk.resolve(job.song, quality: job.preferred);
        check();
        if (resolution is! PlayableResolution ||
            resolution is PreviewResolution) {
          throw const DownloadFailure(DownloadProblem.unavailable);
        }
        final actual = resolution.quality;
        if (actual != job.preferred &&
            (!job.allowLower || actual.index >= job.preferred.index)) {
          throw const DownloadFailure(DownloadProblem.qualityUnavailable);
        }
        final existing = await store.job(job.owner, job.id);
        check();
        final fromSameQuality = existing?.quality == actual;
        final identity = existing?.sourceIdentity;
        final previous = fromSameQuality && identity != null && existing != null
            ? (
                bytes: existing.receivedBytes,
                total: existing.totalBytes,
                etag: existing.entityTag,
                identity: identity,
              )
            : null;
        final uri = Uri.tryParse(resolution.url);
        if (uri == null) {
          throw const DownloadFailure(DownloadProblem.invalidResponse);
        }
        final CompletedTransfer result;
        try {
          result = await transfer.receive(
            uri: uri,
            part: part,
            control: control,
            previous: previous,
            progress: (progress) async {
              check();
              await store.updateJob(
                job.owner,
                job.id,
                AudioDownloadsCompanion(
                  actualQuality: Value(actual.name),
                  receivedBytes: Value(progress.bytes),
                  totalBytes: Value(progress.total),
                  entityTag: Value(progress.etag),
                  sourceIdentity: Value(progress.identity),
                ),
                only: {DownloadState.transferring},
              );
            },
          );
        } on LinkUnavailable {
          // A single normal SDK refresh can replace an expired CDN URL. The
          // same preview/deny/quality rules still apply to the fresh result.
          if (attempt == 0) continue;
          throw const DownloadFailure(DownloadProblem.unavailable);
        }
        check();
        final changed = await store.updateJob(
          job.owner,
          job.id,
          AudioDownloadsCompanion(
            state: Value(DownloadState.publishing.name),
            actualQuality: Value(actual.name),
            extensionName: Value(result.extension),
            receivedBytes: Value(result.size),
            totalBytes: Value(result.size),
            digest: Value(result.digest),
          ),
          only: {DownloadState.transferring},
        );
        if (changed == 0) return;
        stage = DownloadState.publishing;
        check();
        final target = File(
          p.join(part.parent.path, '${job.id}.${result.extension}'),
        );
        await part.rename(target.path);
        check();
        await _readyFile(job);
        return;
      }
    } on TransferCancelled {
      // The caller already wrote the desired paused/queued/removing state.
    } on DownloadFailure catch (error) {
      if (_current(scope)) await _fail(job, error.problem, only: {stage});
    } on MusicSdkException catch (error) {
      if (_current(scope)) {
        await _fail(
          job,
          error.retryable
              ? DownloadProblem.network
              : DownloadProblem.unavailable,
          only: {stage},
        );
      }
    } on FileSystemException {
      if (_current(scope)) {
        await _fail(job, DownloadProblem.storage, only: {stage});
      }
    } catch (_) {
      if (_current(scope)) {
        await _fail(job, DownloadProblem.network, only: {stage});
      }
    }
  }

  Future<void> _readyFile(AudioDownload job) => store.updateJob(
    job.owner,
    job.id,
    AudioDownloadsCompanion(
      state: Value(DownloadState.ready.name),
      entityTag: const Value(null),
      sourceIdentity: const Value(null),
      problem: const Value(null),
    ),
    only: {DownloadState.publishing},
  );

  Future<void> _fail(
    AudioDownload job,
    DownloadProblem failure, {
    required Set<DownloadState> only,
  }) => store.updateJob(
    job.owner,
    job.id,
    AudioDownloadsCompanion(
      state: Value(DownloadState.failed.name),
      problem: Value(failure.name),
    ),
    only: only,
  );

  Future<File> _part(AudioDownload job) async =>
      File(p.join((await directory()).path, '${job.owner}', '${job.id}.part'));

  Future<File?> _file(AudioDownload job) async {
    final ext = job.extensionName;
    if (ext == null ||
        !const {
          'flac',
          'ogg',
          'wav',
          'dsf',
          'm4a',
          'mp3',
          'aac',
        }.contains(ext)) {
      return null;
    }
    return File(p.join((await _part(job)).parent.path, '${job.id}.$ext'));
  }

  Future<LocalDownload?> localSource(
    Song song, {
    AudioQuality? quality,
    int? id,
  }) async {
    final scope = _scope;
    if (scope == null || !_current(scope)) return null;
    final matches = await store.forSong(scope.owner, song.id);
    for (final row in matches.reversed) {
      final actual = row.quality;
      if (actual == null ||
          quality != null && actual != quality ||
          id != null && id != row.id) {
        continue;
      }
      final localHash = actual.hashFor(row.song);
      final requestedHash = actual.hashFor(song);
      if (localHash != null &&
          requestedHash != null &&
          localHash.toLowerCase() != requestedHash.toLowerCase()) {
        continue;
      }
      final lease = await _lease(row, scope, actual);
      if (lease != null) return lease;
    }
    return null;
  }

  Future<LocalDownload?> _lease(
    AudioDownload row,
    _Scope scope,
    AudioQuality quality,
  ) async {
    final file = await _file(row);
    try {
      if (file == null ||
          !await file.exists() ||
          await file.length() != row.totalBytes) {
        if (_current(scope)) {
          await _fail(
            row,
            DownloadProblem.missing,
            only: {DownloadState.ready},
          );
        }
        return null;
      }
      if (!_current(scope) ||
          (await store.job(row.owner, row.id))?.status != DownloadState.ready ||
          !_current(scope)) {
        return null;
      }
      _leases.update(row.id, (count) => count + 1, ifAbsent: () => 1);
      var released = false;
      return LocalDownload(file, quality, () {
        if (released) return;
        released = true;
        final count = (_leases[row.id] ?? 1) - 1;
        if (count == 0) {
          _leases.remove(row.id);
          if (!_closed) {
            unawaited(_purge(row.owner, row.id).catchError((Object _) {}));
          }
        } else {
          _leases[row.id] = count;
        }
      });
    } on FileSystemException {
      return null;
    }
  }

  _Scope _requireScope() =>
      _scope ?? (throw const DownloadFailure(DownloadProblem.unavailable));

  void _requireCurrent(_Scope scope) {
    if (!_current(scope)) throw const TransferCancelled();
  }

  Future<void> dispose() async {
    _closed = true;
    for (final active in _active.values) {
      active.control.cancel();
    }
    await Future.wait(_active.values.map((task) => task.done).toList());
    await _dispatchTask;
    await _recovering;
    await _activity.close();
    await _network.close();
  }
}
