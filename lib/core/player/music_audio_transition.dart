part of 'music_audio_handler.dart';

typedef _PlaybackStamp = ({int request, int? account, Object? queue});

typedef _PlaybackAttempt = ({
  PlaybackQueueRequest request,
  int index,
  Duration? initialPosition,
  bool autoPlay,
  bool recordHistory,
  PlaybackOrder? startOrder,
  Object? queueIdentity,
});

enum PlaybackIssueKind {
  denied,
  unavailable,
  downloadedFileMissing,
  loadFailed,
  startFailed,
}

/// A failure of a specific playback request, not a one-shot toast. An old
/// instance cannot retry a newer request or one from another account.
class PlaybackIssue {
  PlaybackIssue(this.kind, this.song, {this._cause});

  final PlaybackIssueKind kind;
  final Song song;
  final Object? _cause;

  bool get canRetry => kind != PlaybackIssueKind.denied;
  bool reports(Object error) => identical(_cause, error);
}

extension _MusicAudioTransitionRuntime on MusicAudioHandler {
  Future<void> _requestPlayback({
    required PlaybackQueueRequest request,
    required int index,
    Duration? initialPosition,
    bool autoPlay = true,
    bool recordHistory = true,
    PlaybackOrder? startOrder,
    bool reportIssue = true,
    bool skipUnavailable = false,
    int? qualityRevision,
  }) async {
    if (_disposed || index < 0 || index >= request.songs.length) return;
    _loadGeneration++;
    final owner = _playbackStamp;
    bool wantsRequest() =>
        _isCurrentRequest(owner) &&
        (qualityRevision == null || _ownsQualityIntent(qualityRevision));
    if (!wantsRequest()) return;
    final transportRevision = _transportRevision;
    final queueIdentity = identical(request, _queueRequest)
        ? _queueController.identity
        : null;
    final playbackAttempt = (
      request: request,
      index: index,
      initialPosition: initialPosition,
      autoPlay: autoPlay,
      recordHistory: recordHistory,
      startOrder: startOrder,
      queueIdentity: queueIdentity,
    );
    final song = request.songs[index];
    final requestedQuality = _preferredQuality;
    final previousQuality = _settledQualityState;
    _setPlaybackIssue(null);
    _messages.add(null);
    _emitQualityState(
      PlaybackQualityState(requested: requestedQuality, switching: true),
    );
    try {
      for (var attempt = 0; attempt < 2; attempt++) {
        _PreparedPlayback? prepared;
        try {
          prepared = await _preparePlayback(
            song,
            requestedQuality,
            initialPosition: initialPosition,
            owner: owner,
            localOnly: request.origin.kind == PlaybackQueueOriginKind.downloads,
            localId: request.origin.kind == PlaybackQueueOriginKind.downloads
                ? _selectedDownload(request.origin.id, song.id)
                : null,
          );
          if (!wantsRequest()) return;
          if (prepared == null) return;
          await _commitPlayback(
            prepared,
            request: request,
            index: index,
            owner: owner,
            queueIdentity: queueIdentity,
            autoPlay: autoPlay,
            transportRevision: transportRevision,
            recordHistory: recordHistory,
            startOrder: startOrder,
            qualityRevision: qualityRevision,
          );
          return;
        } on MusicSdkException catch (error) {
          if (!wantsRequest()) return;
          if (attempt == 0 && error.deviceRegistrationRequired) {
            await _sdk.registerDevice();
            if (!wantsRequest()) return;
            continue;
          }
          rethrow;
        } finally {
          if (prepared != null &&
              !identical(prepared.audioHandle, _currentAudioHandle)) {
            prepared.audioHandle.release();
          }
        }
      }
    } catch (error) {
      if (!wantsRequest()) return;
      AppLog.error(
        '播放切换失败 quality=${requestedQuality.name}',
        target: 'player.transition',
        error: error,
      );
      if (reportIssue &&
          !(skipUnavailable && error is _PlaybackUnavailableException)) {
        _reportPlaybackIssue(
          error is _PlaybackUnavailableException
              ? error.kind
              : PlaybackIssueKind.loadFailed,
          owner,
          playbackAttempt,
          cause: error,
        );
      }
      rethrow;
    } finally {
      if (_isCurrentRequest(owner) && _qualityState.switching) {
        _emitQualityState(previousQuality);
      }
    }
  }

  Future<_PreparedPlayback?> _preparePlayback(
    Song song,
    AudioQuality requestedQuality, {
    Duration? initialPosition,
    required _PlaybackStamp owner,
    required bool localOnly,
    int? localId,
  }) async {
    if (downloads case final manager?) {
      final local = await manager.localSource(
        song,
        quality: localOnly ? null : requestedQuality,
        id: localId,
      );
      if (!_isCurrentRequest(owner)) {
        local?.release();
        return null;
      }
      if (local != null) {
        return _PreparedPlayback(
          song: song,
          resolution: PlayableResolution(
            url: local.file.uri.toString(),
            quality: local.quality,
          ),
          audioHandle: _PlaybackAudioHandle.local(local),
          initialPosition: initialPosition,
          previewEnd: null,
          requestedQuality: requestedQuality,
        );
      }
    }
    if (localOnly) {
      throw _PlaybackUnavailableException(
        owner,
        PlaybackIssueKind.downloadedFileMissing,
      );
    }
    var resolution = await _sdk.resolve(song, quality: requestedQuality);
    if (!_isCurrentRequest(owner)) return null;
    final denied = resolution is DeniedResolution;
    if (denied || resolution is UnavailableResolution) {
      resolution = await _sdk.resolve(
        song,
        quality: requestedQuality,
        freePreview: true,
      );
    }
    if (!_isCurrentRequest(owner)) return null;
    if (resolution is! PlayableResolution) {
      throw _PlaybackUnavailableException(
        owner,
        denied || resolution is DeniedResolution
            ? PlaybackIssueKind.denied
            : PlaybackIssueKind.unavailable,
      );
    }
    final previewEnd =
        resolution is PreviewResolution && resolution.endMs != null
        ? Duration(milliseconds: resolution.endMs!)
        : null;
    final resolvedSong = _applyResolvedArtwork(song, resolution);
    var resumePosition = initialPosition;
    if (resumePosition != null &&
        previewEnd != null &&
        resumePosition >= previewEnd) {
      resumePosition = Duration.zero;
    }
    final audioHandle = _PlaybackAudioHandle.cache(
      await _audioCache.sourceFor(resolvedSong, resolution),
    );
    return _PreparedPlayback(
      song: resolvedSong,
      resolution: resolution,
      audioHandle: audioHandle,
      initialPosition: resumePosition,
      previewEnd: previewEnd,
      requestedQuality: requestedQuality,
    );
  }

  Future<void> _commitPlayback(
    _PreparedPlayback prepared, {
    required PlaybackQueueRequest request,
    required int index,
    required _PlaybackStamp owner,
    required Object? queueIdentity,
    required bool autoPlay,
    required int transportRevision,
    required bool recordHistory,
    required PlaybackOrder? startOrder,
    required int? qualityRevision,
  }) => _serializeSourceChange(() async {
    bool canCommit() =>
        _isCurrentRequest(owner) &&
        (qualityRevision == null || _ownsQualityIntent(qualityRevision));
    bool stillQueued() =>
        queueIdentity == null ||
        (identical(queueIdentity, _queueController.identity) &&
            _songs.any((song) => song.id == prepared.song.id));

    if (!canCommit() || !stillQueued()) return;
    final previous = (
      handle: _currentAudioHandle,
      position: _player.position,
      playing: _player.playing,
      stamp: _activePlayback,
    );
    final previousAudioHandle = previous.handle;
    bool canRestorePrevious() =>
        previousAudioHandle != null &&
        _ownsPlayback(owner) &&
        previous.stamp?.account == owner.account &&
        identical(previousAudioHandle, _currentAudioHandle);

    Future<void> restorePrevious() async {
      if (canRestorePrevious()) {
        try {
          await _player.setAudioSource(
            previousAudioHandle!.source,
            initialPosition: previous.position,
          );
          if (canRestorePrevious()) {
            if (_shouldStart(transportRevision, otherwise: previous.playing)) {
              _startPlayer(reportIssue: false);
            } else {
              await _player.pause();
            }
            if (canRestorePrevious()) return;
          }
        } catch (error) {
          AppLog.warn('恢复上一音源失败', target: 'player.engine', error: error);
          // Keep the last committed position for a subsequent Play command.
          if (canRestorePrevious()) _setRestoredPosition(previous.position);
        }
      }
      // Only this command owns the engine until the serialized switch
      // completes. Do not briefly start old-account audio or the rejected
      // candidate while a newer request is waiting.
      try {
        await _player.stop();
      } catch (error) {
        AppLog.warn('停止未提交音源失败', target: 'player.engine', error: error);
      }
    }

    final Duration? actualDuration;
    try {
      actualDuration = await _player.setAudioSource(
        prepared.audioHandle.source,
        initialPosition: prepared.initialPosition,
      );
    } catch (_) {
      await restorePrevious();
      rethrow;
    }
    if (!canCommit() || !stillQueued()) {
      await restorePrevious();
      return;
    }
    if (recordHistory) _finishRecommendationSession();
    _audioCache.setActive(prepared.audioHandle.cached);
    _currentAudioHandle = prepared.audioHandle;
    previousAudioHandle?.release();
    _currentMediaDuration = actualDuration;
    _recommendationPlayTracker.activate(
      prepared.song,
      sourceBits: request.origin.profileSourceBits,
      newPlayback: recordHistory,
    );
    _setRestoredPosition(null);
    _previewEnd = prepared.previewEnd;
    _unboundedPreview =
        prepared.resolution is PreviewResolution && prepared.previewEnd == null;
    _heldSeekFailed = false;
    _previewStopped = false;
    if (queueIdentity == null) {
      _prefetchAttemptedSongId = null;
      _loadingMore = false;
      final songs = [...request.songs];
      songs[index] = prepared.song;
      _queueController.replace(request.copyWith(songs: songs), index);
    } else {
      _queueController.selectSong(prepared.song);
    }
    if (startOrder != null) _queueController.setOrder(startOrder);
    _activePlayback = _playbackStamp;
    _publishMediaQueue();
    mediaItem.add(
      _toMediaItem(prepared.song, actualDuration: _currentMediaDuration),
    );
    _emitQueueState(clearError: queueIdentity == null);
    _publishSystemPlaybackState();
    if (prepared.audioHandle.local == null) {
      unawaited(_cacheArtwork(prepared.song, owner));
    }
    _emitQualityState(
      PlaybackQualityState(
        requested: prepared.requestedQuality,
        actual: prepared.resolution is PreviewResolution
            ? AudioQuality.standard
            : prepared.resolution.quality,
        bitRate: prepared.resolution.bitRate,
        preview: prepared.resolution is PreviewResolution,
      ),
    );
    unawaited(_persistQueue());
    if (recordHistory && _isCurrentRequest(owner)) {
      _runPlaybackEffect('记录播放历史', () => _recordPlayed(prepared.song));
    }
    if (!_isCurrentRequest(owner)) return;
    if (_shouldStart(transportRevision, otherwise: autoPlay)) {
      _startPlayer();
    } else {
      await _player.pause();
    }
    if (prepared.audioHandle.local == null &&
        prepared.resolution is! PreviewResolution &&
        prepared.song.needsCanonicalMetadata) {
      unawaited(_refreshTrackMetadata(prepared.song, _activePlayback!));
    }
    _maybePrefetchQueue();
  });

  Future<void> _refreshTrackMetadata(Song song, _PlaybackStamp owner) async {
    if (_sdk case final PlaybackMetadataLookup lookup) {
      final ({String? title, String? artist})? result;
      try {
        result = await lookup.trackMetadata(song);
      } catch (_) {
        // Optional metadata failure leaves clean, usable fallback labels.
        return;
      }
      if (result == null ||
          !_ownsPlayback(owner) ||
          _activePlayback != owner ||
          _index < 0 ||
          _songs[_index].id != song.id) {
        return;
      }
      final updated = _songs[_index].copyWith(
        title: result.title,
        artist: result.artist,
        needsCanonicalMetadata: false,
      );
      _queueController.commit(
        [..._songs]..[_index] = updated,
        _index,
        replacingQueue: false,
      );
      _publishMediaQueue();
      mediaItem.add(
        _toMediaItem(
          updated,
          actualDuration: _currentMediaDuration,
          artworkUri: mediaItem.value?.artUri,
        ),
      );
      _emitQueueState();
      unawaited(_persistQueue());
    }
  }

  void _reportPlaybackIssue(
    PlaybackIssueKind kind,
    _PlaybackStamp owner,
    _PlaybackAttempt attempt, {
    Object? cause,
  }) {
    if (!_isCurrentRequest(owner)) return;
    final song = attempt.request.songs[attempt.index];
    if (attempt.queueIdentity != null &&
        (!identical(attempt.queueIdentity, _queueController.identity) ||
            !_songs.any((entry) => entry.id == song.id))) {
      return;
    }
    _setPlaybackIssue((
      issue: PlaybackIssue(kind, song, cause: cause),
      owner: owner,
      attempt: attempt,
    ));
  }

  void _setPlaybackIssue(
    ({PlaybackIssue issue, _PlaybackAttempt attempt, _PlaybackStamp owner})?
    pending,
  ) {
    if (_disposed || identical(pending, _pendingPlaybackIssue)) return;
    _pendingPlaybackIssue = pending;
    _playbackIssues.add(pending?.issue);
  }

  void _emitQualityState(PlaybackQualityState state) {
    if (_disposed) return;
    if (!state.switching) _settledQualityState = state;
    _qualityState = state;
    _qualityStates.add(state);
  }

  Future<void> _cacheArtwork(Song song, _PlaybackStamp owner) async {
    const prefetchSize = 720;
    final artworkUrl = normalizeArtworkUrl(song.artworkUrl, size: prefetchSize);
    if (artworkUrl == null) return;
    try {
      final file = await ArtworkCacheService.instance.getFile(
        url: artworkUrl,
        cacheId: 'song:${song.id}',
        pixelSize: prefetchSize,
      );
      if (!_isCurrentRequest(owner) ||
          _index < 0 ||
          _index >= _songs.length ||
          _songs[_index].id != song.id) {
        return;
      }
      mediaItem.add(
        _toMediaItem(
          _songs[_index],
          actualDuration: _currentMediaDuration,
          artworkUri: Uri.file(file.path),
        ),
      );
    } catch (_) {
      // The remote artwork URI remains usable when local prefetch fails.
    }
  }

  Song _applyResolvedArtwork(Song song, PlayableResolution resolution) {
    final artworkUrl = resolution.artworkUrl?.trim();
    final normalizedArtworkUrl = normalizeArtworkUrl(artworkUrl);
    if (normalizedArtworkUrl == null ||
        normalizedArtworkUrl == normalizeArtworkUrl(song.artworkUrl)) {
      return song;
    }
    return song.copyWith(artworkUrl: artworkUrl);
  }

  bool _isCurrentRequest(_PlaybackStamp owner) =>
      !_disposed &&
      owner.request == _loadGeneration &&
      (owner.account == null ||
          (accountSession!.isCurrent(owner.account!) &&
              accountSession!.snapshot.authenticated));

  _PlaybackStamp get _playbackStamp => (
    request: _loadGeneration,
    account: accountSession?.generation,
    queue: _queueController.identity,
  );

  bool _ownsPlayback(_PlaybackStamp owner) =>
      _isCurrentRequest(owner) && owner.queue == _queueController.identity;

  Future<void> _pauseAtQueueEnd(
    _PlaybackStamp owner, {
    required int transportRevision,
  }) async {
    bool ownsEnd() =>
        _ownsPlayback(owner) && transportRevision == _transportRevision;
    if (!ownsEnd()) return;
    await _player.pause();
    if (ownsEnd()) await _player.seek(Duration.zero);
  }

  Future<void> _restartCompletedTrack(_PlaybackStamp owner) async {
    if (!_ownsPlayback(owner) || _index < 0 || _index >= _songs.length) return;
    _recommendationPlayTracker.activate(
      _songs[_index],
      sourceBits: _queueRequest?.origin.profileSourceBits ?? 0,
    );
    final transportRevision = _transportRevision;
    await seek(Duration.zero);
    if (_ownsPlayback(owner) && transportRevision == _transportRevision) {
      await play();
    }
  }

  Future<void> _advanceAfterCompletion() async {
    final source = _currentAudioHandle;
    var owner = _playbackStamp;
    final transportRevision = _transportRevision;
    bool ownsCompletion() =>
        _ownsPlayback(owner) && transportRevision == _transportRevision;
    if (source == null ||
        _qualityState.switching ||
        !ownsCompletion() ||
        identical(_advancingSource, source) ||
        _player.processingState != ProcessingState.completed) {
      return;
    }
    _advancingSource = source;

    // Retrying another unavailable track is allowed only if the request
    // started by this loop, not an intervening user action, still owns it.
    bool acceptOwnFailedRequest(_PlaybackStamp failed) {
      if (failed.account != owner.account ||
          failed.queue != owner.queue ||
          !_ownsPlayback(failed)) {
        return false;
      }
      owner = failed;
      return ownsCompletion();
    }

    try {
      _finishRecommendationSession();
      if (!ownsCompletion()) return;
      if (_order == PlaybackOrder.repeatOne) {
        await _restartCompletedTrack(owner);
        return;
      }
      if (_order == PlaybackOrder.shuffle) {
        while (_queueController.hasShuffleCandidates ||
            _queueRequest?.hasMore == true) {
          try {
            await _skipToNextInternal(skipUnavailable: true);
            return;
          } on _PlaybackUnavailableException catch (error) {
            if (!acceptOwnFailedRequest(error.owner)) return;
            _messages.add('已跳过一首暂时无法播放的歌曲');
          }
        }
        await _pauseAtQueueEnd(owner, transportRevision: transportRevision);
        return;
      }

      var candidate = _index + 1;
      var wrapped = false;
      while (ownsCompletion()) {
        if (candidate >= _songs.length && _queueRequest?.hasMore == true) {
          await loadMoreQueue();
          if (!ownsCompletion()) return;
        }
        if (candidate >= _songs.length) {
          if (_order == PlaybackOrder.repeatAll &&
              !wrapped &&
              _songs.isNotEmpty) {
            candidate = 0;
            wrapped = true;
          } else {
            await _pauseAtQueueEnd(owner, transportRevision: transportRevision);
            return;
          }
        }
        if (candidate == _index && wrapped) {
          if (_songs.length == 1) {
            await _restartCompletedTrack(owner);
          } else {
            await _pauseAtQueueEnd(owner, transportRevision: transportRevision);
          }
          return;
        }
        final request = _queueRequest;
        if (request == null) return;
        try {
          await _requestPlayback(
            request: request,
            index: candidate,
            initialPosition: Duration.zero,
            autoPlay: true,
            recordHistory: true,
            skipUnavailable: true,
          );
          return;
        } on _PlaybackUnavailableException catch (error) {
          if (!acceptOwnFailedRequest(error.owner)) return;
          _messages.add('${request.songs[candidate].title} 暂时无法播放，已跳过');
          candidate += 1;
        }
      }
    } catch (error) {
      AppLog.error('自动切换下一首失败', target: 'player.transition', error: error);
      if (ownsCompletion() && identical(source, _currentAudioHandle)) {
        _messages.add('暂时无法切换到下一首，请稍后重试');
      }
    } finally {
      if (identical(_advancingSource, source)) _advancingSource = null;
    }
  }

  void _enforcePreviewEnd(Duration position) {
    final end = _previewEnd;
    if (_disposed || end == null || _previewStopped || position < end) return;
    _previewStopped = true;
    unawaited(_player.pause());
    _messages.add('试听片段已结束');
  }
}

int? _selectedDownload(String? origin, String songId) {
  if (origin == null) return null;
  final divider = origin.indexOf('/');
  if (divider < 1 || origin.substring(divider + 1) != songId) return null;
  return int.tryParse(origin.substring(0, divider));
}

class _PreparedPlayback {
  const _PreparedPlayback({
    required this.song,
    required this.resolution,
    required this.audioHandle,
    required this.initialPosition,
    required this.previewEnd,
    required this.requestedQuality,
  });

  final Song song;
  final PlayableResolution resolution;
  final _PlaybackAudioHandle audioHandle;
  final Duration? initialPosition;
  final Duration? previewEnd;
  final AudioQuality requestedQuality;
}

class _PlaybackAudioHandle {
  _PlaybackAudioHandle.cache(CachedAudioHandle handle)
    : cached = handle,
      local = null,
      source = handle.source;

  _PlaybackAudioHandle.local(LocalDownload handle)
    : cached = null,
      local = handle,
      source = AudioSource.uri(handle.file.uri);

  final AudioSource source;
  final CachedAudioHandle? cached;
  final LocalDownload? local;

  void release() {
    cached?.release();
    local?.release();
  }
}

class _PlaybackUnavailableException extends MusicSdkException {
  const _PlaybackUnavailableException(this.owner, this.kind)
    : super('当前歌曲暂时无法播放');
  final _PlaybackStamp owner;
  final PlaybackIssueKind kind;
}
