part of 'music_audio_handler.dart';

/// A menu or picker must not update a different queue or account while open.
typedef PlaybackQueueEditTarget = ({Object? queue, int? account});

extension MusicAudioQueueCommands on MusicAudioHandler {
  void _maybePrefetchQueue() {
    _prefetchTimer?.cancel();
    if (_disposed || _queueState?.error != null) return;
    final request = _queueRequest;
    if (request == null || !request.hasMore || request.source == null) return;
    final remaining = _index < 0 ? _songs.length : _songs.length - _index - 1;
    if (remaining == 0) {
      unawaited(loadMoreQueue().catchError((_) {}));
      return;
    }
    if (remaining > 2 || _index < 0 || _index >= _songs.length) return;
    final source = request.source;
    final songId = _songs[_index].id;
    if (_prefetchAttemptedSongId == songId) return;
    _prefetchTimer = Timer(const Duration(seconds: 5), () {
      if (!identical(_queueRequest?.source, source) ||
          _index < 0 ||
          _index >= _songs.length ||
          _songs[_index].id != songId) {
        return;
      }
      _prefetchAttemptedSongId = songId;
      unawaited(loadMoreQueue().catchError((_) {}));
    });
  }

  void _emitQueueState({Object? error, bool clearError = false}) {
    final request = _queueRequest;
    if (_disposed) return;
    if (request == null) {
      _queueState = null;
      _queueStates.add(null);
      queueTitle.add('');
      return;
    }
    final state = PlaybackQueueState(
      origin: request.origin,
      songs: _songs,
      currentIndex: _index,
      order: _order,
      hasMore: request.hasMore,
      loadingMore: _loadingMore,
      error: clearError ? null : error ?? _queueState?.error,
    );
    _queueState = state;
    _queueStates.add(state);
    queueTitle.add(request.origin.displayTitle);
  }

  Future<void> loadMoreQueue() async {
    if (_disposed) return;
    final identity = _queueController.identity;
    final current = _loadMoreOperation;
    if (current != null && identical(_loadMoreIdentity, identity)) {
      return current;
    }
    final generation = accountSession?.generation;
    bool ownsLoad() =>
        !_disposed &&
        identical(_queueController.identity, identity) &&
        (generation == null || accountSession!.isCurrent(generation));
    _loadMoreIdentity = identity;
    final request = _queueRequest;
    final source = request?.source;
    if (request == null || source == null || !request.hasMore) {
      return;
    }
    late final Future<void> tracked;
    tracked =
        () async {
          _loadingMore = true;
          _emitQueueState(clearError: true);
          Object? loadError;
          var paginationChanged = false;
          try {
            Set<String>? previousIds;
            // Cached/local tracks can overlap several remote pages. Do not
            // turn overlap into EOF or poll indefinitely on a broken source.
            for (var attempt = 0; attempt < 4; attempt++) {
              final nextPage = _queueRequest!.nextPage;
              final page = await source.loadPage(
                PlaybackQueueLoadRequest(
                  page: nextPage,
                  currentIndex: _index,
                  songs: _songs,
                  position: position,
                ),
              );
              if (!ownsLoad() || _queueRequest?.hasMore != true) return;
              if (page.page != nextPage ||
                  page.pageSize < 1 ||
                  (page.songs.isEmpty && page.hasMore == true)) {
                throw const FormatException('Invalid playback queue page');
              }
              final ids = page.songs.map((song) => song.id).toSet();
              if (previousIds != null &&
                  previousIds.length == ids.length &&
                  previousIds.containsAll(ids)) {
                throw const FormatException('Repeated playback queue page');
              }
              final hasMore = canLoadNextPage(
                loadedItemCount: 0,
                lastPageItemCount: page.songs.length,
                pageSize: page.pageSize,
                page: page.page,
                total: page.total,
                hasMore: page.hasMore,
              );
              final appended = _queueController.append(page.songs);
              _queueController.updatePagination(
                nextPage: nextPage + 1,
                hasMore: hasMore,
                total: page.total,
              );
              paginationChanged = true;
              if (appended) _publishMediaQueue();
              if (appended || !hasMore) return;
              previousIds = ids;
            }
            throw const FormatException('Too many overlapping queue pages');
          } catch (error) {
            if (!ownsLoad()) return;
            loadError = error;
            AppLog.warn('播放队列加载更多失败', target: 'player.queue', error: error);
            rethrow;
          } finally {
            if (ownsLoad()) {
              _loadingMore = false;
              _emitQueueState(error: loadError);
              if (paginationChanged) unawaited(_persistQueue());
            }
          }
        }().whenComplete(() {
          if (identical(_loadMoreOperation, tracked)) {
            _loadMoreOperation = null;
            _maybePrefetchQueue();
          }
        });
    _loadMoreOperation = tracked;
    return tracked;
  }

  Future<void> setPlaybackOrder(PlaybackOrder order) async {
    if (_disposed) return;
    _queueController.setOrder(order);
    _emitQueueState();
    _publishSystemPlaybackState();
    unawaited(_persistQueue());
  }

  Future<void> _removeQueueItemAt(int index) async {
    if (_disposed) return;
    if (!_queueController.removeAt(index)) return;
    _clearRemovedPlaybackIssue();
    _publishMediaQueue();
    _emitQueueState();
    _publishSystemPlaybackState();
    unawaited(_persistQueue());
  }

  Future<void> clearUpcoming() async {
    if (_disposed) return;
    if (!_queueController.clearUpcoming()) return;
    _clearRemovedPlaybackIssue();
    _publishMediaQueue();
    _emitQueueState();
    _publishSystemPlaybackState();
    unawaited(_persistQueue());
  }

  void _clearRemovedPlaybackIssue() {
    final pending = _pendingPlaybackIssue;
    if (pending != null &&
        pending.attempt.queueIdentity != null &&
        !_songs.any((song) => song.id == pending.issue.song.id)) {
      _setPlaybackIssue(null);
    }
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (_disposed) return;
    if (!_queueController.move(oldIndex, newIndex)) return;
    _publishMediaQueue();
    _emitQueueState();
    _publishSystemPlaybackState();
    unawaited(_persistQueue());
  }

  Future<int?> _accountUserId() => accountSession != null
      ? Future.value(accountSession!.userId)
      : _sdk.authState().then(
          (snapshot) => snapshot.authenticated ? snapshot.userId : null,
        );

  Future<void> _persistQueue() {
    final store = queueStore;
    final request = _queueRequest;
    if (store == null || request == null) return Future<void>.value();
    final generation = accountSession?.generation;
    final accountId = _accountUserId();
    final snapshot = PlaybackQueueSnapshot(
      request: request,
      currentIndex: _index,
      order: _order,
      positionMs: position.inMilliseconds,
    );
    late final Future<void> next;
    next = _persistTail.catchError((_) {}).then((_) async {
      final userId = await accountId;
      if (accountSession != null && !accountSession!.isCurrent(generation!)) {
        return;
      }
      if (userId != null) await store.write(userId, snapshot);
    });
    _persistTail = next;
    return next.catchError((Object error) {
      AppLog.warn('保存播放队列失败', target: 'player.queue', error: error);
    });
  }

  Future<void> _restoreQueue() async {
    final store = queueStore;
    if (store == null) return;
    final owner = _playbackStamp;
    final userId = await _accountUserId();
    if (userId == null || !_ownsPlayback(owner)) return;
    final snapshot = await store.read(userId);
    if (snapshot == null ||
        snapshot.request.songs.isEmpty ||
        !_ownsPlayback(owner) ||
        _queueRequest != null) {
      return;
    }
    final restoredSource = await queueSourceFactory?.restore(
      snapshot.request.origin,
      pageSize: snapshot.request.pageSize,
    );
    if (!_ownsPlayback(owner) || _queueRequest != null) return;
    _queueController.replace(
      snapshot.request.copyWith(
        source: restoredSource,
        hasMore: restoredSource != null && snapshot.request.hasMore,
      ),
      snapshot.currentIndex,
    );
    _queueController.setOrder(snapshot.order);
    _setRestoredPosition(Duration(milliseconds: snapshot.positionMs));
    _currentMediaDuration = null;
    _publishMediaQueue();
    if (_index >= 0) mediaItem.add(_toMediaItem(_songs[_index]));
    _emitQueueState();
    _publishSystemPlaybackState();
  }

  /// Before the engine has a source, persist and publish the same position
  /// that play() will use to resume the restored song.
  void _setRestoredPosition(Duration? value) {
    if (_restoredPosition == value) return;
    _restoredPosition = value;
    if (!_disposed) _positions.add(position);
  }

  Future<void> clearQueue() async {
    if (_disposed) return;
    _invalidatePlayback();
    await _serializeSourceChange(() async {
      await _persistTail.catchError((_) {});
      try {
        await _stopCurrentAudio();
      } finally {
        _queueController.clear();
        _loadingMore = false;
        _previewEnd = null;
        _previewStopped = false;
        _emitQueueState();
        _setRestoredPosition(null);
        _currentMediaDuration = null;
        queue.add(const []);
        mediaItem.add(null);
        _publishSystemPlaybackState();
      }
    });
  }
}
