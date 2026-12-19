import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/downloads/download_store.dart';
import 'package:kgmusic/core/downloads/download_transfer.dart';
import 'package:kgmusic/core/logging/app_log.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:path/path.dart' as p;

typedef _Scope = ({int owner, int generation});
typedef _PhysicalAudio = ({
  int owner,
  String songId,
  AudioQuality quality,
  String hash,
});
typedef _Recovery = ({_Scope scope, Future<void> done});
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
  final _copies = <_PhysicalAudio, Future<void>>{};
  final _purges = <int, Future<void>>{};
  static const _validatedDigest = 'audio-v1:';
  _Scope? _ready;
  _Recovery? _recovering;
  bool _closed = false;
  Future<void>? _dispatchTask;
  bool _rerun = false;
  bool _networkAllowed = true;
  bool get networkAllowed => _networkAllowed;
  final _network = StreamController<bool>.broadcast(sync: true);
  Stream<bool> get networkChanges => _network.stream;
  final _activity = StreamController<bool>.broadcast(sync: true);
  Stream<bool> get activity => _activity.stream.distinct();

  bool? _backgroundAvailable;
  bool? get backgroundAvailable => _backgroundAvailable;
  final _background = StreamController<bool?>.broadcast(sync: true);
  Stream<bool?> get backgroundChanges => _background.stream;

  void setBackgroundAvailable(bool? value) {
    if (_closed || _backgroundAvailable == value) return;
    _backgroundAvailable = value;
    _background.add(value);
  }

  Future<void> setNetworkAllowed(bool allowed) async {
    if (_closed || allowed == _networkAllowed) return;
    _networkAllowed = allowed;
    _network.add(allowed);
    final owner = _scope?.owner;
    if (!allowed && owner != null) {
      for (final task in _active.entries.toList()) {
        final changed = await store.returnClaim(owner, task.key);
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
    if (scope == null) return;

    while (_current(scope) && _ready != scope) {
      final previous = _recovering;
      if (previous != null) {
        // Only callers of the same account generation inherit its outcome.
        // A stale cancellation must not abort a fresh account's recovery.
        if (previous.scope == scope) return previous.done;
        try {
          await previous.done;
        } catch (_) {
          // The new generation will independently check its own persisted state.
        }
        continue;
      }
      final operation = _restore(scope).whenComplete(() => _recovering = null);
      _recovering = (scope: scope, done: operation);
      return operation;
    }
  }

  Future<void> _restore(_Scope scope) async {
    try {
      await _recover(scope);
    } on TransferCancelled {
      if (_current(scope)) rethrow;
      return;
    } catch (error, stack) {
      _logFailure('recovery', error, stack);
      if (_current(scope)) rethrow;
      return;
    }
    if (_current(scope)) {
      _ready = scope;
      _schedule();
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
        await _stopIfUnclaimed(owner, id);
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
    await _finishDetaching(owner, await store.detachGroup(owner, group));
  }

  Future<void> removeFromGroup(int group, int id) async {
    final owner = _requireScope().owner;
    if (await store.detachMember(owner, group, id)) {
      await _finishDetaching(owner, [id]);
    }
  }

  Future<void> _finishDetaching(int owner, Iterable<int> ids) async {
    DownloadFailure? cleanupFailure;
    try {
      for (final id in ids) {
        if ((await store.job(owner, id))?.status != DownloadState.removing) {
          await _stopIfUnclaimed(owner, id);
          continue;
        }
        try {
          await _finishRemoving(owner, id);
        } on DownloadFailure catch (error) {
          cleanupFailure ??= error;
        }
      }
      if (cleanupFailure != null) throw cleanupFailure;
    } finally {
      _schedule();
    }
  }

  Future<void> _stopIfUnclaimed(int owner, int id) async {
    if (await store.returnInactiveClaim(owner, id)) {
      _active[id]?.control.cancel();
    }
  }

  /// Removing a tombstone retries cleanup, never the transfer.
  Future<void> remove(int id) async {
    final owner = _requireScope().owner;
    if (!await store.markRemoving(owner, id)) return;
    try {
      await _finishRemoving(owner, id);
    } finally {
      _schedule();
    }
  }

  Future<void> _finishRemoving(int owner, int id) async {
    final active = _active[id];
    active?.control.cancel();
    await active?.done;
    if ((_leases[id] ?? 0) == 0) await _purge(owner, id);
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

  Future<void> _purge(int owner, int id) => _purges.putIfAbsent(
    id,
    () => _purgeFiles(owner, id).whenComplete(() {
      _purges.remove(id);
    }),
  );

  Future<void> _purgeFiles(int owner, int id) async {
    final job = await store.job(owner, id);
    if (job == null || job.status != DownloadState.removing) return;
    try {
      final part = await _part(job);
      if (await part.exists()) await part.delete();
      final file = await _file(job);
      if (file != null && await file.exists()) await file.delete();
      await store.delete(owner, id);
    } catch (error, stack) {
      _logFailure('cleanup', error, stack, jobId: id);
      final problem = error is FileSystemException
          ? DownloadProblem.storage
          : DownloadProblem.internal;
      await store.updateJob(
        owner,
        id,
        AudioDownloadsCompanion(problem: Value(problem.persistedCode)),
        only: {DownloadState.removing},
      );
      throw DownloadFailure(problem);
    }
  }

  Future<void> _recover(_Scope scope) async {
    // A previous session can still be releasing a file or closing a socket.
    await Future.wait(_active.values.map((task) => task.done).toList());
    if (!_current(scope)) return;
    await store.repairOrphanedJobs(scope.owner);
    for (final job in await store.jobs(scope.owner)) {
      if (!_current(scope)) return;
      try {
        switch (job.status) {
          case DownloadState.transferring:
            await store.returnClaim(scope.owner, job.id);
          case DownloadState.publishing:
            await _recoverPublication(job, scope);
          case DownloadState.removing:
            if ((_leases[job.id] ?? 0) != 0) break;
            try {
              await _purge(scope.owner, job.id);
            } on DownloadFailure {
              // Keep the tombstone and its recorded cleanup error; other
              // jobs still recover and the user can retry removal.
            }
          case DownloadState.queued:
          case DownloadState.paused:
          case DownloadState.ready:
          case DownloadState.failed:
            break;
        }
      } on FileSystemException {
        if (_current(scope)) {
          await _fail(job, DownloadProblem.storage, only: {job.status});
        }
      } on DownloadFailure catch (error) {
        if (_current(scope)) {
          await _fail(job, error.problem, only: {job.status});
        }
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
    final info = await DownloadTransfer.inspect(
      candidate,
      check: () => _requireCurrent(scope),
    );
    if (info.digest != job.digest ||
        info.size != job.totalBytes ||
        info.extension != job.extensionName) {
      await _fail(job, DownloadProblem.invalidResponse, only: {job.status});
      return;
    }
    _requireCurrent(scope);
    if (candidate.path != target.path) await candidate.rename(target.path);
    if (_current(scope)) await _readyFile(job, info.digest);
  }

  void _schedule() {
    _rerun = true;
    if (_dispatchTask != null || _ready == null || _closed) return;
    final task = _dispatch()
        .catchError((Object error, StackTrace stack) {
          _rerun = false;
          _logFailure('dispatch', error, stack);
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
        if (!await store.claim(scope.owner, job.id)) continue;
        final state = (await store.job(scope.owner, job.id))?.status;
        if (state != DownloadState.transferring) continue;
        // No await between the final policy check and registration. A
        // policy change either stops this claim or can see it in _active.
        if (!_current(scope) || !_networkAllowed) {
          await store.returnClaim(scope.owner, job.id);
          continue;
        }
        final control = DownloadControl();
        // Register before executing transfer work. Store commands are
        // serialized in SQLite; a cancellation posted while claiming
        // can then find this control before its resolver is touched.
        final done = Future<void>.microtask(() => _run(job, scope, control))
            .catchError((Object error, StackTrace stack) {
              _logFailure('persist task', error, stack, jobId: job.id);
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
      check();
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
        final hash = downloadHash(job.song, actual);
        final key = hash == null
            ? null
            : (
                owner: job.owner,
                songId: job.songId,
                quality: actual,
                hash: hash,
              );
        final copy = key == null ? null : await _claimCopy(key, check);
        try {
          check();
          if (key != null && await _reuseVerified(job, key, check)) {
            return;
          }
          final existing = await store.job(job.owner, job.id);
          check();
          final fromSameQuality = existing?.quality == actual;
          final identity = existing?.sourceIdentity;
          final previous =
              fromSameQuality && identity != null && existing != null
              ? (
                  bytes: existing.receivedBytes,
                  total: existing.totalBytes,
                  etag: existing.entityTag,
                  identity: identity,
                )
              : null;
          final uri = DownloadTransfer.parseSource(resolution.url);
          if (uri == null) {
            throw const DownloadFailure(DownloadProblem.invalidResponse);
          }
          final result = await transfer.receive(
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
          await _readyFile(job, result.digest);
          return;
        } on LinkUnavailable {
          // Refresh through the usual SDK once; recheck quality/identity.
          if (attempt != 0) {
            throw const DownloadFailure(DownloadProblem.unavailable);
          }
        } finally {
          if (key != null && copy != null) {
            _copies.remove(key);
            copy.complete();
          }
        }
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
    } catch (error, stack) {
      _logFailure(stage.name, error, stack, jobId: job.id);
      if (_current(scope)) {
        await _fail(job, DownloadProblem.internal, only: {stage});
      }
    }
  }

  void _logFailure(String stage, Object error, StackTrace stack, {int? jobId}) {
    // Exception messages from the transfer/DB may include the signed
    // resource URL or a persisted song snapshot. Log the type only.
    AppLog.warn(
      '下载失败 stage=$stage job=${jobId ?? '-'} type=${error.runtimeType}',
      target: 'downloads',
      stackTrace: stack,
    );
  }

  Future<Completer<void>> _claimCopy(
    _PhysicalAudio key,
    void Function() check,
  ) async {
    while (true) {
      final pending = _copies[key];
      if (pending == null) break;
      await pending;
      check();
    }
    final copy = Completer<void>();
    _copies[key] = copy.future;
    return copy;
  }

  Future<bool> _reuseVerified(
    AudioDownload current,
    _PhysicalAudio key,
    void Function() check,
  ) async {
    for (final row in await store.forSong(key.owner, key.songId)) {
      if (row.quality != key.quality ||
          downloadHash(row.song, key.quality) != key.hash) {
        continue;
      }
      try {
        await _verifyReadyFile(row, check);
      } on DownloadFailure catch (error) {
        check();
        await _fail(row, error.problem, only: {DownloadState.ready});
        continue;
      } on FileSystemException {
        continue;
      }
      check();
      if (await store.moveToReady(key.owner, current.id, row.id)) {
        await _purge(key.owner, current.id);
        return true;
      }
    }
    return false;
  }

  Future<void> _readyFile(AudioDownload job, String digest) => store.updateJob(
    job.owner,
    job.id,
    AudioDownloadsCompanion(
      state: Value(DownloadState.ready.name),
      digest: Value('$_validatedDigest$digest'),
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
      problem: Value(failure.persistedCode),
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

  Future<File> _verifyReadyFile(
    AudioDownload row,
    void Function() check,
  ) async {
    final file = await _file(row);
    if (file == null ||
        !await file.exists() ||
        await file.length() != row.totalBytes) {
      throw const DownloadFailure(DownloadProblem.missing);
    }
    final digest = row.digest;
    if (digest?.startsWith(_validatedDigest) != true) {
      // Old downloads used magic-only checks. Verify them once when reused or
      // opened, not by blocking startup on a scan of the entire library.
      final info = await DownloadTransfer.inspect(file);
      if (info.extension != row.extensionName ||
          info.size != row.totalBytes ||
          (digest != null && info.digest != digest)) {
        throw const DownloadFailure(DownloadProblem.invalidResponse);
      }
      check();
      await store.updateJob(
        row.owner,
        row.id,
        AudioDownloadsCompanion(
          digest: Value('$_validatedDigest${info.digest}'),
        ),
        only: {DownloadState.ready},
      );
    }
    return file;
  }

  Future<LocalDownload?> _lease(
    AudioDownload row,
    _Scope scope,
    AudioQuality quality,
  ) async {
    try {
      final file = await _verifyReadyFile(row, () => _requireCurrent(scope));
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
            unawaited(
              _purge(row.owner, row.id).catchError((
                Object error,
                StackTrace stack,
              ) {
                if (error is! DownloadFailure) {
                  _logFailure('lease cleanup', error, stack, jobId: row.id);
                }
              }),
            );
          }
        } else {
          _leases[row.id] = count;
        }
      });
    } on DownloadFailure catch (error) {
      if (_current(scope)) {
        await _fail(row, error.problem, only: {DownloadState.ready});
      }
      return null;
    } on FileSystemException {
      return null;
    } on TransferCancelled {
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
    await _recovering?.done;
    await Future.wait(_purges.values.toList());
    await _activity.close();
    await _network.close();
    await _background.close();
  }
}
