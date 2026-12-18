import 'dart:async';

import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/models/pagination.dart';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:kgmusic/core/cache/artwork_cache.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/logging/app_log.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/player/audio_player_port.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/player/playback_queue_controller.dart';
import 'package:kgmusic/core/player/playback_queue_sources.dart';
import 'package:kgmusic/core/player/playback_queue_store.dart';
import 'package:kgmusic/core/recommendation/recommendation_queue_source.dart';
import 'package:kgmusic/core/recommendation/recommendation_play_tracker.dart';
import 'package:kgmusic/core/player/system_media_projection.dart';

part 'music_audio_queue.dart';
part 'music_audio_transition.dart';

class MusicAudioHandler extends BaseAudioHandler
    with SeekHandler, WidgetsBindingObserver {
  MusicAudioHandler(
    this._sdk,
    this._recordPlayed,
    this._audioCache, {
    PlaybackProfileRecorder? recordRecommendationPlayback,
    this.queueStore,
    this.queueSourceFactory,
    this.accountSession,
    this.downloads,
    AudioPlayerPort? player,
    Future<void> Function()? configureSession,
    AudioQuality initialQuality = AudioQuality.standard,
    Future<void> Function(AudioQuality)? persistPreferredQuality,
    bool observeLifecycle = true,
    bool restoreQueueOnStart = true,
  }) : _player = player ?? JustAudioPlayerPort(),
       _preferredQuality = initialQuality,
       _acceptedQuality = initialQuality,
       _qualityState = PlaybackQualityState(requested: initialQuality),
       _persistPreferredQuality = persistPreferredQuality ?? _ignoreQuality,
       _recommendationPlayTracker = RecommendationPlayTracker(
         recordRecommendationPlayback ??
             (_, {required listened, required sourceBits}) async {},
       ) {
    _subscriptions.add(
      _player.playbackEventStream.listen((event) {
        _updateRecommendationClock();
        _broadcastState(event);
      }),
    );
    _subscriptions.add(
      _player.processingStateStream.distinct().listen((state) {
        _updateRecommendationClock();
        if (state == ProcessingState.completed) {
          unawaited(_advanceAfterCompletion());
        }
      }),
    );
    _subscriptions.add(
      _player.positionStream.listen((position) {
        _enforcePreviewEnd(position);
        _updateRecommendationClock();
        if (!_disposed && _restoredPosition == null) _positions.add(position);
      }),
    );
    if (accountSession case final session?) {
      _subscriptions.add(
        session.generationChanges.listen((_) {
          _setPlaybackIssue(null);
          _messages.add(null);
        }),
      );
    }
    _observingLifecycle = observeLifecycle;
    if (_observingLifecycle) WidgetsBinding.instance.addObserver(this);
    unawaited(
      (configureSession ?? _configureSession)().catchError((Object error) {
        AppLog.warn('配置音频会话失败', target: 'player.engine', error: error);
      }),
    );
    if (restoreQueueOnStart) {
      unawaited(
        _restoreQueue().catchError((Object error) {
          AppLog.warn('恢复播放队列失败', target: 'player.queue', error: error);
        }),
      );
    }
  }

  final PlayerSdk _sdk;
  final AccountSession? accountSession;
  final DownloadManager? downloads;
  final Future<void> Function(Song) _recordPlayed;
  final AudioCache _audioCache;
  final PlaybackQueueStore? queueStore;
  final PlaybackQueueSourceFactory? queueSourceFactory;
  final AudioPlayerPort _player;
  final Future<void> Function(AudioQuality) _persistPreferredQuality;
  final RecommendationPlayTracker _recommendationPlayTracker;
  final _positions = StreamController<Duration>.broadcast();
  final StreamController<String?> _messages = StreamController.broadcast();
  final StreamController<PlaybackQualityState> _qualityStates =
      StreamController.broadcast(sync: true);
  final StreamController<PlaybackQueueState?> _queueStates =
      StreamController.broadcast(sync: true);
  final PlaybackQueueController _queueController = PlaybackQueueController();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  int _loadGeneration = 0;
  int _transportRevision = 0;
  bool _userWantsPlayback = false;

  bool _shouldStart(int revision, {required bool otherwise}) =>
      revision == _transportRevision ? otherwise : _userWantsPlayback;
  AudioQuality _preferredQuality;
  AudioQuality _acceptedQuality;
  int _qualityRevision = 0;
  Future<void> _qualityWriteTail = Future<void>.value();
  PlaybackQualityState _qualityState;
  late PlaybackQualityState _settledQualityState = _qualityState;
  Duration? _previewEnd;
  bool _previewStopped = false;
  bool _unboundedPreview = false;
  bool _heldSeekFailed = false;
  _PlaybackAudioHandle? _currentAudioHandle;
  Future<void> _commitTail = Future<void>.value();
  final _playbackIssues = StreamController<PlaybackIssue?>.broadcast();
  ({PlaybackIssue issue, _PlaybackAttempt attempt, _PlaybackStamp owner})?
  _pendingPlaybackIssue;
  _PlaybackStamp? _activePlayback;
  final _playbackEffects = <Future<void>>{};
  Future<void> _persistTail = Future<void>.value();
  _PlaybackAudioHandle? _advancingSource;
  PlaybackQueueRequest? get _queueRequest => _queueController.request;
  PlaybackQueueState? _queueState;
  bool _loadingMore = false;
  Future<void>? _loadMoreOperation;
  Object? _loadMoreIdentity;
  Timer? _prefetchTimer;
  String? _prefetchAttemptedSongId;
  Duration? _restoredPosition;
  Duration? _currentMediaDuration;
  bool _observingLifecycle = false;
  bool _disposed = false;

  PlaybackIssue? get playbackIssue {
    final pending = _pendingPlaybackIssue;
    return pending != null && _isCurrentRequest(pending.owner)
        ? pending.issue
        : null;
  }

  Stream<PlaybackIssue?> get playbackIssueStream => _playbackIssues.stream;

  Future<void> retryPlaybackIssue(PlaybackIssue issue) async {
    final pending = _pendingPlaybackIssue;
    if (pending == null ||
        !issue.canRetry ||
        !identical(playbackIssue, issue)) {
      return;
    }
    final attempt = pending.attempt;
    final request = attempt.queueIdentity == null
        ? attempt.request
        : _queueRequest;
    final index = attempt.queueIdentity == null
        ? attempt.index
        : _songs.indexWhere((song) => song.id == issue.song.id);
    if (request == null ||
        index < 0 ||
        (attempt.queueIdentity != null &&
            !identical(attempt.queueIdentity, _queueController.identity))) {
      _setPlaybackIssue(null);
      return;
    }
    try {
      await _requestPlayback(
        request: request,
        index: index,
        initialPosition: attempt.initialPosition,
        autoPlay: attempt.autoPlay,
        recordHistory: attempt.recordHistory,
        startOrder: attempt.startOrder,
      );
    } catch (_) {
      // Current failures have already replaced the issue; a retry click
      // should not also enqueue a generic error.
    }
  }

  double get volume => _player.volume;
  Stream<double> get volumeStream => _player.volumeStream;

  Future<void> setVolume(double gain) async {
    if (!_disposed && gain.isFinite) await _player.setVolume(gain.clamp(0, 1));
  }

  Stream<Duration> get positionStream => _positions.stream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;
  Stream<String?> get messages => _messages.stream;
  Stream<PlaybackQualityState> get qualityStateStream => _qualityStates.stream;
  Stream<PlaybackQueueState?> get queueStateStream => _queueStates.stream;
  PlaybackQualityState get qualityState => _qualityState;
  PlaybackQueueState? get queueState => _queueState;
  Duration get position => _restoredPosition ?? _player.position;
  List<Song> get _songs => _queueController.songs;
  int get _index => _queueController.currentIndex;
  PlaybackOrder get _order => _queueController.order;
  List<Song> get songs => _songs;
  int get currentIndex => _index;
  bool get isRecommendationQueue =>
      _queueRequest?.source is RecommendationFeedbackSource;

  PlaybackQueueEditTarget get queueEditTarget =>
      (queue: _queueController.identity, account: accountSession?.generation);

  bool supportsQueuePlacement(PlaybackQueuePlacement placement) {
    if (_disposed ||
        _queueRequest?.origin.kind == PlaybackQueueOriginKind.downloads ||
        isRecommendationQueue) {
      return false;
    }
    // These modes do not advance to the adjacent slot automatically.
    return placement == PlaybackQueuePlacement.end ||
        (_order != PlaybackOrder.repeatOne && _order != PlaybackOrder.shuffle);
  }

  Future<PlaybackQueueEditResult> insertQueueSong(
    Song song,
    PlaybackQueuePlacement placement, {
    required PlaybackQueueEditTarget target,
  }) async {
    var result = PlaybackQueueEditResult.unchanged;
    if (_qualityState.switching) return PlaybackQueueEditResult.busy;
    await _serializeSourceChange(() async {
      if (queueEditTarget != target || _disposed) {
        result = PlaybackQueueEditResult.stale;
        return;
      }
      if (_qualityState.switching) {
        result = PlaybackQueueEditResult.busy;
        return;
      }
      if (!supportsQueuePlacement(placement)) {
        result = PlaybackQueueEditResult.unsupported;
        return;
      }
      final empty = _songs.isEmpty;
      if (!_queueController.insert(song, placement)) return;
      if (empty) {
        // Make the paused selection reachable from the mini-player while
        // leaving the engine untouched until the user explicitly plays it.
        _setRestoredPosition(Duration.zero);
        mediaItem.add(_toMediaItem(song));
      }
      _publishMediaQueue();
      _emitQueueState();
      _publishSystemPlaybackState();
      unawaited(_persistQueue());
      result = PlaybackQueueEditResult.changed;
    });
    return result;
  }

  Future<void> _configureSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  Future<void> playSong(
    Song song, {
    List<Song>? queueSongs,
    PlaybackQueueRequest? queueRequest,
    PlaybackOrder? startOrder,
  }) async {
    final request =
        queueRequest ??
        PlaybackQueueRequest.snapshot(
          title: '播放队列',
          songs: queueSongs?.isNotEmpty == true ? queueSongs! : [song],
        );
    var nextQueue = request.songs.isEmpty ? [song] : request.songs;
    var nextIndex = nextQueue.indexWhere((item) => item.id == song.id);
    if (nextIndex < 0) {
      nextIndex = 0;
    } else if (request.origin.kind == PlaybackQueueOriginKind.downloads &&
        _selectedDownload(request.origin.id, song.id) != null) {
      // The browser may group distinct resources by song id. Preserve the
      // exact snapshot accompanying the user's selected, versioned file.
      nextQueue = List.of(nextQueue)..[nextIndex] = song;
    }
    await _requestPlayback(
      request: request.copyWith(songs: nextQueue),
      index: nextIndex,
      startOrder: startOrder,
      initialPosition: Duration.zero,
      autoPlay: true,
      recordHistory: true,
    );
  }

  bool _ownsQualityIntent(int revision) =>
      !_disposed && revision == _qualityRevision;

  Future<void> _writeQualityPreference(AudioQuality quality, int revision) {
    // Storage writes must finish in order: guarding memory alone cannot
    // prevent an earlier write from overwriting the next launch's preference.
    final next = _qualityWriteTail.catchError((_) {}).then((_) async {
      if (_ownsQualityIntent(revision)) await _persistPreferredQuality(quality);
    });
    _qualityWriteTail = next;
    return next;
  }

  Future<void> setPlaybackQuality(AudioQuality quality) async {
    if (_disposed) return;
    final revision = ++_qualityRevision;
    final owner = _playbackStamp;
    final rollbackQuality = _acceptedQuality;
    _preferredQuality = rollbackQuality;
    PlaybackQualityState? rollbackState;
    _PlaybackStamp? reloadOwner;
    try {
      await _writeQualityPreference(quality, revision);
      if (!_ownsQualityIntent(revision)) return;
      _preferredQuality = quality;

      // A preference can still apply to future tracks after the user has
      // changed songs/accounts, but must not reload that new audio source.
      if (!_ownsPlayback(owner)) {
        _acceptedQuality = quality;
        return;
      }
      final request = _queueRequest;
      if (request == null || _index < 0 || _index >= _songs.length) {
        _acceptedQuality = quality;
        _emitQualityState(PlaybackQualityState(requested: quality));
        return;
      }
      final settled = _settledQualityState;
      if (request.origin.kind == PlaybackQueueOriginKind.downloads) {
        _acceptedQuality = quality;
        _emitQualityState(
          PlaybackQualityState(requested: quality, actual: settled.actual),
        );
        return;
      }
      if (settled.requested == quality &&
          settled.actual == quality &&
          !_qualityState.switching) {
        _acceptedQuality = quality;
        return;
      }
      rollbackState = settled;
      AppLog.info(
        '切换播放音质 ${rollbackQuality.name} -> ${quality.name}',
        target: 'player.quality',
      );
      // Read transport after saving the preference, not at button press:
      // position and play/pause can both change while storage is busy.
      final reload = _requestPlayback(
        request: request,
        index: _index,
        initialPosition: position,
        autoPlay: _player.playing,
        recordHistory: false,
        reportIssue: false,
        qualityRevision: revision,
      );
      reloadOwner = _playbackStamp;
      await reload;
      if (_ownsQualityIntent(revision)) _acceptedQuality = quality;
    } catch (_) {
      if (!_ownsQualityIntent(revision)) return;
      if (reloadOwner == null || _ownsPlayback(reloadOwner)) {
        _preferredQuality = rollbackQuality;
        if (rollbackState != null) {
          _emitQualityState(
            PlaybackQualityState(
              requested: rollbackQuality,
              actual: rollbackState.actual,
              bitRate: rollbackState.bitRate,
              preview: rollbackState.preview,
            ),
          );
        }
        try {
          await _writeQualityPreference(rollbackQuality, revision);
        } catch (error) {
          AppLog.warn('恢复播放音质偏好失败', target: 'player.quality', error: error);
        }
      }
      if (!_ownsQualityIntent(revision)) return;
      AppLog.warn('切换播放音质失败', target: 'player.quality');
      rethrow;
    }
  }

  @override
  Future<void> removeQueueItemAt(int index) => _removeQueueItemAt(index);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_persistQueue());
    }
  }

  MediaItem _toMediaItem(
    Song song, {
    Duration? actualDuration,
    Uri? artworkUri,
  }) => SystemMediaProjection.mediaItemForSong(
    song,
    actualDuration: actualDuration,
    artworkUri: artworkUri,
  );

  void _publishMediaQueue() {
    queue.add(
      List.generate(
        _songs.length,
        (index) => _toMediaItem(
          _songs[index],
          actualDuration: index == _index ? _currentMediaDuration : null,
        ),
        growable: false,
      ),
    );
  }

  void _publishSystemPlaybackState([PlaybackEvent? event]) {
    playbackState.add(
      SystemMediaProjection.playbackState(
        event: event ?? _player.playbackEvent,
        positionOverride: _restoredPosition,
        playing: _player.playing,
        order: _order,
        currentIndex: _index,
        speed: _player.speed,
      ),
    );
  }

  void _startPlayer({bool reportIssue = true}) {
    if (_disposed) return;
    final loaded = _activePlayback;
    final owner = _playbackStamp;
    final revision = _transportRevision;
    final audioHandle = _currentAudioHandle;
    if (loaded == null ||
        loaded.account != owner.account ||
        audioHandle == null ||
        !_ownsPlayback(owner)) {
      return;
    }
    final startPosition = position;

    bool ownsStart() =>
        _ownsPlayback(owner) &&
        _transportRevision == revision &&
        identical(audioHandle, _currentAudioHandle);

    // just_audio completes play() only after pause, stop, or completion. Never
    // await it from the serialized transition or later switches deadlock.
    unawaited(
      Future<void>.sync(_player.play).catchError((Object error) async {
        AppLog.error('播放器启动播放失败', target: 'player.engine', error: error);
        if (!reportIssue || !ownsStart()) return;
        final request = _queueRequest;
        final index = _index;
        if (request == null || index < 0 || index >= request.songs.length) {
          return;
        }
        _reportPlaybackIssue(PlaybackIssueKind.startFailed, owner, (
          request: request,
          index: index,
          initialPosition: startPosition,
          autoPlay: true,
          recordHistory: false,
          startOrder: null,
          queueIdentity: _queueController.identity,
        ));
        // Some native starts fail after the engine optimistically set playing.
        // Don't pause whatever starts next or a retry already underway.
        try {
          await _serializeSourceChange(() async {
            if (ownsStart()) await _player.pause();
          });
        } catch (error) {
          AppLog.warn('停止失败的播放启动', target: 'player.engine', error: error);
        }
      }),
    );
  }

  @override
  Future<void> play() async {
    if (_disposed) return;
    _transportRevision++;
    _userWantsPlayback = true;
    if (_qualityState.switching) return;
    if (playbackIssue case final issue?
        when issue.kind == PlaybackIssueKind.startFailed) {
      await retryPlaybackIssue(issue);
      return;
    }
    final owner = _playbackStamp;
    if (_previewEnd != null &&
        (_previewStopped || _player.position >= _previewEnd!)) {
      await seek(Duration.zero);
      if (!_ownsPlayback(owner)) return;
    }
    final request = _queueRequest;
    if (_player.processingState == ProcessingState.idle &&
        request != null &&
        _index >= 0 &&
        _index < request.songs.length) {
      await _requestPlayback(
        request: request,
        index: _index,
        initialPosition: _restoredPosition,
        autoPlay: true,
        recordHistory: false,
      );
      return;
    }
    _startPlayer();
  }

  @override
  Future<void> pause() async {
    if (_disposed) return;
    _transportRevision++;
    _userWantsPlayback = false;
    await _player.pause();
    unawaited(_persistQueue());
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) =>
      switch (button) {
        MediaButton.media => _player.playing ? pause() : play(),
        MediaButton.next => skipToNext(),
        MediaButton.previous => skipToPrevious(),
      };

  /// Lane for repeated transport seeks, tied to the committed decoder source.
  /// Queue metadata duration and system-level seek buttons do not prove that
  /// the current stream supports random access.
  Object? get heldSeekSource =>
      _player.processingState == ProcessingState.ready ? _seekableSource : null;

  _PlaybackAudioHandle? get _seekableSource {
    final owner = _activePlayback;
    final source = _currentAudioHandle;
    final duration = _heldSeekLimit;
    if (owner == null ||
        !_ownsPlayback(owner) ||
        source == null ||
        _heldSeekFailed ||
        _qualityState.switching ||
        _restoredPosition != null ||
        _unboundedPreview ||
        duration == null ||
        duration <= Duration.zero ||
        (source.local == null && source.cached?.canSeek != true)) {
      return null;
    }
    return source;
  }

  Duration? get _heldSeekLimit {
    final duration = _player.playbackEvent.duration ?? _currentMediaDuration;
    if (duration == null) return null;
    final preview = _previewEnd;
    return preview != null && preview < duration ? preview : duration;
  }

  Future<bool> seekHeld(
    Object source,
    Duration step, {
    required bool Function() stillRequested,
  }) async {
    var repeat = false;
    await _serializeSourceChange(() async {
      if (!stillRequested() || !identical(_seekableSource, source)) return;
      if (_player.processingState == ProcessingState.buffering) {
        // The previous seek may be buffering. Wait for readiness instead of
        // stacking decoder commands or forcing a new user gesture.
        repeat = true;
        return;
      }
      if (_player.processingState != ProcessingState.ready) return;
      final duration = _heldSeekLimit!;
      // Avoid explicitly seeking to EOF, which may be interpreted as a natural
      // completion and advance the queue on some decoders.
      const guard = Duration(milliseconds: 250);
      final upper = duration > guard ? duration - guard : Duration.zero;
      final current = _player.position;
      final next = current + step;
      final target = next < Duration.zero
          ? Duration.zero
          : next > upper
          ? upper
          : next;
      if (step == Duration.zero ||
          (step > Duration.zero && target <= current) ||
          (step < Duration.zero && target >= current)) {
        return;
      }
      try {
        await seek(target);
        repeat =
            identical(_seekableSource, source) &&
            target > Duration.zero &&
            target < upper;
      } catch (error) {
        if (identical(_currentAudioHandle, source)) {
          _heldSeekFailed = true;
        }
        AppLog.warn('快进快退失败', target: 'player.engine', error: error);
      }
    });
    return repeat;
  }

  @override
  Future<void> seek(Duration position) async {
    if (_disposed) return;
    var target = position < Duration.zero ? Duration.zero : position;
    if (_restoredPosition != null) {
      _setRestoredPosition(target);
      _publishSystemPlaybackState();
      return;
    }
    final owner = _playbackStamp;
    final end = _previewEnd;
    if (end != null && target >= end) {
      target = end;
      _previewStopped = true;
      await _player.pause();
    } else {
      _previewStopped = false;
    }
    if (_ownsPlayback(owner)) await _player.seek(target);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) =>
      setPlaybackOrder(
        SystemMediaProjection.applyRepeatMode(_order, repeatMode),
      );

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) =>
      setPlaybackOrder(
        SystemMediaProjection.applyShuffleMode(_order, shuffleMode),
      );

  Future<void> _serializeSourceChange(Future<void> Function() command) {
    final next = _commitTail.catchError((_) {}).then((_) => command());
    _commitTail = next;
    return next;
  }

  void _invalidatePlayback() {
    _loadGeneration++;
    _transportRevision++;
    _userWantsPlayback = false;
    _setPlaybackIssue(null);
    _messages.add(null);
    _prefetchTimer?.cancel();
    _prefetchAttemptedSongId = null;
    _emitQualityState(PlaybackQualityState(requested: _preferredQuality));
  }

  Future<void> _stopCurrentAudio() async {
    try {
      await _player.stop();
    } finally {
      _finishRecommendationSession();
      _audioCache.setActive(null);
      _currentAudioHandle?.release();
      _currentAudioHandle = null;
      _activePlayback = null;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    _invalidatePlayback();
    unawaited(_persistQueue());
    await _serializeSourceChange(() async {
      await _stopCurrentAudio();
      await super.stop();
    });
  }

  /// Flushes playback state and releases native audio resources exactly once.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _loadGeneration += 1;
    _prefetchTimer?.cancel();
    if (_observingLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
      _observingLifecycle = false;
    }
    await _disposeStep('等待音源切换结束', () => _commitTail);
    await _disposeStep('等待音质偏好保存', () => _qualityWriteTail);
    await _disposeStep('保存播放队列', _persistQueue);
    _finishRecommendationSession();
    await _disposeStep('等待播放记录保存', () async {
      await Future.wait(_playbackEffects.toList());
    });
    await _disposeStep('停止播放器', _player.stop);
    _audioCache.setActive(null);
    _currentAudioHandle?.release();
    _currentAudioHandle = null;
    for (final subscription in _subscriptions) {
      await _disposeStep('取消播放器订阅', subscription.cancel);
    }
    _subscriptions.clear();
    await _disposeStep('释放播放器', _player.dispose);
    await _disposeStep('关闭播放进度流', _positions.close);
    await _disposeStep('关闭播放器消息流', _messages.close);
    await _disposeStep('关闭播放错误流', _playbackIssues.close);
    await _disposeStep('关闭音质状态流', _qualityStates.close);
    await _disposeStep('关闭队列状态流', _queueStates.close);
  }

  Future<void> _disposeStep(
    String description,
    Future<void> Function() operation,
  ) async {
    try {
      await operation();
    } catch (error, stackTrace) {
      AppLog.warn(
        '$description失败',
        target: 'player.dispose',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> skipToNext() => _skipToNextInternal();

  Future<void> _skipToNextInternal({
    bool honorRepeatOne = true,
    bool skipUnavailable = false,
  }) async {
    if (_disposed) return;
    if (_songs.isEmpty || _index < 0) return;
    final owner = _playbackStamp;
    final transportRevision = _transportRevision;
    if (honorRepeatOne && _order == PlaybackOrder.repeatOne) {
      await seek(Duration.zero);
      if (_ownsPlayback(owner) &&
          _shouldStart(transportRevision, otherwise: true)) {
        await play();
      }
      return;
    }
    if (_order == PlaybackOrder.shuffle) {
      if (!_queueController.hasShuffleCandidates &&
          _queueRequest?.hasMore == true) {
        await loadMoreQueue();
        if (!_ownsPlayback(owner)) return;
      }
      if (_queueController.hasShuffleCandidates) {
        final target = _queueController.takeRandomIndex();
        if (target != null) {
          await _requestPlayback(
            request: _queueRequest!,
            index: target,
            initialPosition: Duration.zero,
            autoPlay: _shouldStart(transportRevision, otherwise: true),
            recordHistory: true,
            skipUnavailable: skipUnavailable,
          );
          return;
        }
      }
    }
    if (_index + 1 >= _songs.length && _queueRequest?.hasMore == true) {
      await loadMoreQueue();
      if (!_ownsPlayback(owner)) return;
    }
    if (_index + 1 >= _songs.length) {
      if (_order == PlaybackOrder.repeatAll) {
        await _requestPlayback(
          request: _queueRequest!,
          index: 0,
          initialPosition: Duration.zero,
          autoPlay: _shouldStart(transportRevision, otherwise: true),
          recordHistory: true,
          skipUnavailable: skipUnavailable,
        );
        return;
      }
      _loadGeneration += 1;
      _setPlaybackIssue(null);
      await _pauseAtQueueEnd(
        _playbackStamp,
        transportRevision: transportRevision,
      );
      return;
    }
    final request = _queueRequest;
    if (request == null) return;
    await _requestPlayback(
      request: request,
      index: _index + 1,
      initialPosition: Duration.zero,
      autoPlay: _shouldStart(transportRevision, otherwise: true),
      recordHistory: true,
      skipUnavailable: skipUnavailable,
    );
  }

  @override
  Future<void> skipToPrevious() async {
    if (_disposed) return;
    if (_index <= 0) {
      if (_order == PlaybackOrder.repeatAll && _songs.length > 1) {
        final request = _queueRequest;
        if (request == null) return;
        await _requestPlayback(
          request: request,
          index: _songs.length - 1,
          initialPosition: Duration.zero,
          autoPlay: true,
          recordHistory: true,
        );
        return;
      }
      await seek(Duration.zero);
      return;
    }
    final request = _queueRequest;
    if (request == null) return;
    await _requestPlayback(
      request: request,
      index: _index - 1,
      initialPosition: Duration.zero,
      autoPlay: true,
      recordHistory: true,
    );
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    final request = _queueRequest;
    if (request == null || index < 0 || index >= _songs.length) return;
    await _requestPlayback(
      request: request,
      index: index,
      initialPosition: Duration.zero,
      autoPlay: true,
      recordHistory: index != _index,
    );
  }

  Future<void> dislikeCurrent() async {
    final feedback = _recommendationFeedbackContext();
    final source = _queueRequest?.source;
    final RecommendationFeedbackSource? feedbackSource =
        source is RecommendationFeedbackSource
        ? source as RecommendationFeedbackSource
        : null;
    if (feedback == null || feedbackSource == null) return;
    await _skipToNextInternal(honorRepeatOne: false);
    feedbackSource.reportDislike(feedback);
  }

  RecommendationFeedbackContext? _recommendationFeedbackContext() {
    final source = _queueRequest?.source;
    if (source is! RecommendationFeedbackSource ||
        _index < 0 ||
        _index >= _songs.length) {
      return null;
    }
    return RecommendationFeedbackContext(
      song: _songs[_index],
      remainSongCount: (_songs.length - _index - 1).clamp(0, _songs.length),
      position: _player.position,
    );
  }

  void _broadcastState(PlaybackEvent event) =>
      _publishSystemPlaybackState(event);

  void _updateRecommendationClock() => _recommendationPlayTracker.update(
    playing:
        !_disposed &&
        _player.playing &&
        _player.processingState == ProcessingState.ready,
  );

  void _runPlaybackEffect(String label, Future<void> Function() operation) {
    late final Future<void> task;
    task = Future<void>.sync(operation)
        .catchError((Object error) {
          AppLog.warn('$label失败', target: 'player.effects', error: error);
        })
        .whenComplete(() => _playbackEffects.remove(task));
    _playbackEffects.add(task);
  }

  void _finishRecommendationSession() =>
      _runPlaybackEffect('保存本地推荐画像', _recommendationPlayTracker.finish);
}

Future<void> _ignoreQuality(AudioQuality _) async {}

class PlaybackQualityState {
  const PlaybackQualityState({
    required this.requested,
    this.actual,
    this.bitRate,
    this.switching = false,
    this.preview = false,
  });

  final AudioQuality requested;
  final AudioQuality? actual;
  final int? bitRate;
  final bool switching;
  final bool preview;

  int? get bitRateKbps {
    final value = bitRate;
    if (value == null || value <= 0) return null;
    return value >= 10000 ? value ~/ 1000 : value;
  }

  bool get fellBack => actual != null && actual != requested;
}
