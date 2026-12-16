import 'dart:async';

import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_remote.dart';
import 'package:kgmusic/core/library/library_store.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/music_sdk.dart';

/// Owns validation and in-flight work for one account's playlist windows.
class PlaylistTrackLoader {
  PlaylistTrackLoader(this._store, this._remote, {DateTime Function()? now})
    : _now = now ?? _store.database.now;

  static const freshFor = Duration(minutes: 15);
  static const _maxSnapshotPages = 200;

  final LibraryStore _store;
  final LibraryRemote _remote;
  final DateTime Function() _now;
  final _scopes = <String, _TrackLoadScope>{};

  _TrackLoadScope _scope(String id) =>
      _scopes.putIfAbsent(id, _TrackLoadScope.new);

  bool isWriting(String id) => _scopes[id]?.isWriting ?? false;

  int firstUncoveredPage(String id, int prefix, int pageSize) {
    final scope = _scopes[id];
    var page = prefix ~/ pageSize + 1;
    // A fetched window may omit unavailable tracks; known wire progress
    // still advances even when the local rows don't fill that window.
    while (_fresh(scope?.validated[(page, pageSize)]?.at)) {
      page++;
    }
    return page;
  }

  void requireConfirmedWrite(String id) {
    if (_scopes[id]?.needsReconciliation == true) {
      throw const PlaylistWriteUnconfirmed();
    }
  }

  void markWriteUnconfirmed(String id) => _scope(id).needsReconciliation = true;

  Future<void> duringWrite(String id, Future<void> Function() write) async {
    requireConfirmedWrite(id);
    final scope = _scope(id);
    scope.activeWrites++;
    scope.invalidate();
    try {
      await write();
    } finally {
      scope.activeWrites--;
      scope.invalidate();
    }
  }

  Future<SearchPage> page(
    String localId, {
    required int page,
    required int pageSize,
    required bool forceRefresh,
    required bool Function() isCurrent,
  }) async {
    final scope = _scope(localId);
    if (!isCurrent()) throw const StaleSessionException();
    if (scope.isWriting) throw _pageSuperseded;
    if (scope.needsReconciliation) {
      // Reconcile by read only. Partial pages cannot confirm a missing track.
      if (!await refreshAll(localId, isCurrent: isCurrent) || !isCurrent()) {
        throw _pageSuperseded;
      }
      if (scope.isWriting || !identical(_scopes[localId], scope)) {
        throw _pageSuperseded;
      }
      forceRefresh = false;
    } else if (forceRefresh) {
      scope.invalidate();
    } else if (scope.snapshot case final snapshot?) {
      await snapshot;
      if (!isCurrent()) throw const StaleSessionException();
      if (scope.isWriting || !identical(_scopes[localId], scope)) {
        throw _pageSuperseded;
      }
    }

    final key = (page, pageSize);
    final existing = scope.pages[key];
    if (existing != null) return existing;
    final revision = scope.revision;
    bool canCommit() => isCurrent() && scope.revision == revision;
    late final Future<SearchPage> tracked;
    tracked =
        _loadPage(
          localId,
          page: page,
          pageSize: pageSize,
          scope: scope,
          forceRefresh: forceRefresh,
          canCommit: canCommit,
        ).whenComplete(() {
          if (identical(scope.pages[key], tracked)) scope.pages.remove(key);
        });
    scope.pages[key] = tracked;
    return tracked;
  }

  Future<SearchPage> _loadPage(
    String localId, {
    required int page,
    required int pageSize,
    required _TrackLoadScope scope,
    required bool forceRefresh,
    required bool Function() canCommit,
  }) async {
    final playlist = await _store.playlist(localId);
    if (!canCommit()) throw _pageSuperseded;
    if (playlist == null) throw const MusicSdkException('歌单已不存在');
    final local = await _store.playlistTracksPage(
      localId,
      page: page,
      pageSize: pageSize,
      completeSnapshot: playlist.tracksLoaded,
    );
    if (!canCommit()) throw _pageSuperseded;

    final key = (page, pageSize);
    final verified = scope.validated[key]?.at;
    final fullUpdated = playlist.fullSnapshotUpdatedAt;
    if (!forceRefresh &&
        (_fresh(verified) ||
            (playlist.tracksLoaded &&
                (_fresh(fullUpdated) || playlist.count == 0)))) {
      return SearchPage(
        songs: local,
        page: page,
        pageSize: pageSize,
        total: playlist.tracksLoaded
            ? playlist.trackSnapshotCount ?? playlist.count
            : playlist.count,
      );
    }

    final remote = await _remote.fetchTracksPage(
      playlist,
      page: page,
      pageSize: pageSize,
    );
    if (!canCommit()) throw _pageSuperseded;
    _validatePage(remote, page, pageSize);
    final signature = remote.songs.map((song) => song.id).join('\u0000');
    if (signature.isNotEmpty &&
        scope.validated.entries.any(
          (entry) =>
              entry.key.$1 != page &&
              entry.key.$2 == remote.pageSize &&
              _fresh(entry.value.at) &&
              entry.value.signature == signature,
        )) {
      throw const MusicSdkException('歌单分页重复，请刷新后重试');
    }

    _rejectUnconfirmedEmpty(
      remote,
      hadTracks: playlist.count > 0 || local.isNotEmpty,
    );
    final start = (remote.page - 1) * remote.pageSize;
    final end = !_remoteHasNextPage(remote)
        ? (remote.total ?? start + remote.songs.length).clamp(
            0,
            start + remote.songs.length,
          )
        : null;
    final completeCoverage =
        end != null &&
        Iterable<int>.generate(page - 1, (index) => index + 1).every((number) {
          final previous = scope.validated[(number, remote.pageSize)];
          return previous != null &&
              _fresh(previous.at) &&
              (previous.total == null ||
                  remote.total == null ||
                  previous.total == remote.total);
        });
    final committed = await _store.database.transaction(() async {
      if (!canCommit()) return false;
      await _store.replacePlaylistTrackPage(
        localId,
        remote.songs,
        startPosition: start,
        pageSize: remote.pageSize,
        totalCount: remote.total,
        terminalPosition: end,
        completeCoverage: completeCoverage,
      );
      if (!canCommit()) throw _pageSuperseded;
      return true;
    });
    if (!committed || !canCommit()) throw _pageSuperseded;
    scope.validated[(page, remote.pageSize)] = (
      at: _now(),
      total: remote.total,
      signature: signature,
    );
    return remote;
  }

  Future<bool> refreshAll(
    String localId, {
    required bool Function() isCurrent,
  }) {
    final scope = _scope(localId);
    if (scope.isWriting || !isCurrent()) return Future.value(false);
    final existing = scope.snapshot;
    if (existing != null) return existing;
    scope.invalidate();
    final revision = scope.revision;
    bool canCommit() => isCurrent() && scope.revision == revision;
    late final Future<bool> tracked;
    tracked = _loadSnapshot(localId, canCommit: canCommit)
        .then((committed) {
          if (committed && canCommit()) scope.needsReconciliation = false;
          return committed && canCommit();
        })
        .whenComplete(() {
          if (identical(scope.snapshot, tracked)) scope.snapshot = null;
        });
    scope.snapshot = tracked;
    return tracked;
  }

  Future<bool> _loadSnapshot(
    String localId, {
    required bool Function() canCommit,
  }) async {
    final playlist = await _store.playlist(localId);
    if (playlist == null || !canCommit()) return false;
    final songs = <Song>[];
    final known = <String>{};
    for (var page = 1; page <= _maxSnapshotPages; page += 1) {
      final remote = await _remote.fetchTracksPage(playlist, page: page);
      if (!canCommit()) return false;
      _validatePage(remote, page, LibraryRemote.pageSize);
      _rejectUnconfirmedEmpty(remote, hadTracks: playlist.count > 0);
      final previousCount = songs.length;
      songs.addAll(remote.songs.where((song) => known.add(song.id)));
      if (remote.songs.isNotEmpty && songs.length == previousCount) {
        throw const MusicSdkException('歌单分页重复，请刷新后重试');
      }
      if (_remoteHasNextPage(remote)) continue;
      try {
        return await _store.database.transaction(() async {
          if (!canCommit()) return false;
          await _store.replacePlaylistTracksAtomic(
            localId,
            songs,
            remoteTotalCount: remote.total,
          );
          if (!canCommit()) throw _pageSuperseded;
          return true;
        });
      } on MusicSdkException catch (error) {
        if (identical(error, _pageSuperseded)) return false;
        rethrow;
      }
    }
    throw const MusicSdkException('歌单分页未完成，请刷新后重试');
  }

  bool _fresh(DateTime? date) =>
      date != null && _now().difference(date) < freshFor;

  static void _validatePage(SearchPage result, int page, int pageSize) {
    final start = (page - 1) * result.pageSize;
    final total = result.total;
    if (result.page != page ||
        result.pageSize < 1 ||
        result.pageSize > pageSize ||
        result.songs.length > result.pageSize ||
        (total != null &&
            (total < 0 ||
                (result.songs.isEmpty
                    ? total > start
                    : total < start + result.songs.length)))) {
      throw const MusicSdkException('歌单分页数据无效，请刷新后重试');
    }
  }

  static void _rejectUnconfirmedEmpty(
    SearchPage page, {
    required bool hadTracks,
  }) {
    if (page.page == 1 &&
        page.songs.isEmpty &&
        page.total == null &&
        hadTracks) {
      throw const MusicSdkException('云端未确认歌单已清空，请刷新后重试');
    }
  }

  static bool _remoteHasNextPage(SearchPage page) {
    if (page.songs.isEmpty) return false;
    final total = page.total;
    if (total == null) return page.songs.length >= page.pageSize;
    return page.page * page.pageSize < total;
  }

  void cancelAll() {
    for (final scope in _scopes.values) {
      scope.invalidate();
    }
    _scopes.clear();
  }

  void invalidatePlaylistPages(String localId) =>
      _scopes[localId]?.invalidate();
}

const _pageSuperseded = MusicSdkException('歌单已变化，请重试加载', retryable: true);

class _TrackLoadScope {
  int revision = 0;
  int activeWrites = 0;
  bool needsReconciliation = false;
  bool get isWriting => activeWrites != 0;
  Future<bool>? snapshot;
  final pages = <(int, int), Future<SearchPage>>{};
  final validated =
      <(int, int), ({DateTime at, int? total, String signature})>{};

  void invalidate() {
    revision++;
    snapshot = null;
    pages.clear();
    validated.clear();
  }
}
