import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/lyrics_repository.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/lyric.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';

/// In-memory UI port. No native engine, account, or network is involved.
class PlayerUiHandler extends BaseAudioHandler implements MusicAudioHandler {
  PlayerUiHandler({List<Song>? songs})
    : songs =
          songs ??
          const [
            Song(
              id: 'demo',
              title: '测试歌曲',
              artist: '测试歌手',
              hashes: AudioHashes(standard: 'hash'),
            ),
          ] {
    selectSong(0);
    playbackState.add(
      PlaybackState(processingState: AudioProcessingState.ready),
    );
  }

  int _currentIndex = 0;
  bool holdSeekable = false;
  Object _source = Object();
  final heldSeekSteps = <Duration>[];

  void selectSong(int index) {
    _source = Object();
    _currentIndex = index;
    final song = songs[index];
    mediaItem.add(
      MediaItem(
        id: song.id,
        title: song.title,
        artist: song.artistLabel,
        artUri: song.artworkUrl == null ? null : Uri.parse(song.artworkUrl!),
        duration: const Duration(minutes: 4),
      ),
    );
  }

  @override
  final List<Song> songs;
  @override
  int get currentIndex => _currentIndex;
  @override
  bool get isRecommendationQueue => false;
  @override
  Duration get position => const Duration(seconds: 38);
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream =>
      Stream.value(const Duration(minutes: 4));
  @override
  Stream<Duration> get bufferedPositionStream => const Stream.empty();
  @override
  Stream<String?> get messages => const Stream.empty();
  final _issues = StreamController<PlaybackIssue?>.broadcast();
  PlaybackIssue? _issue;
  int issueRetries = 0;

  @override
  PlaybackIssue? get playbackIssue => _issue;
  @override
  Stream<PlaybackIssue?> get playbackIssueStream => _issues.stream;

  void setPlaybackIssue(PlaybackIssue? issue) {
    _issue = issue;
    _issues.add(issue);
  }

  @override
  Future<void> retryPlaybackIssue(PlaybackIssue issue) async {
    if (!identical(issue, _issue) || !issue.canRetry) return;
    issueRetries++;
    setPlaybackIssue(null);
  }

  PlaybackQualityState _qualityState = const PlaybackQualityState(
    requested: AudioQuality.standard,
  );
  final _quality = StreamController<PlaybackQualityState>.broadcast();

  void setSourcePreparing(bool value) {
    _qualityState = PlaybackQualityState(
      requested: AudioQuality.standard,
      switching: value,
    );
    _quality.add(_qualityState);
  }

  @override
  PlaybackQualityState get qualityState => _qualityState;
  @override
  Stream<PlaybackQualityState> get qualityStateStream => _quality.stream;
  @override
  PlaybackQueueState get queueState => PlaybackQueueState(
    origin: const PlaybackQueueOrigin(
      kind: PlaybackQueueOriginKind.dailyRecommendations,
      title: '每日推荐',
    ),
    songs: songs,
    currentIndex: currentIndex,
    order: PlaybackOrder.sequential,
    hasMore: false,
  );
  @override
  Stream<PlaybackQueueState?> get queueStateStream => const Stream.empty();

  @override
  PlaybackQueueEditTarget get queueEditTarget => (queue: this, account: null);

  @override
  bool supportsQueuePlacement(PlaybackQueuePlacement placement) => true;

  final playRequests = <({Song song, PlaybackOrder? order})>[];

  @override
  Future<void> playSong(
    Song song, {
    List<Song>? queueSongs,
    PlaybackQueueRequest? queueRequest,
    PlaybackOrder? startOrder,
  }) async {
    playRequests.add((song: song, order: startOrder));
  }

  final queueEdits = <(Song, PlaybackQueuePlacement)>[];

  @override
  Future<PlaybackQueueEditResult> insertQueueSong(
    Song song,
    PlaybackQueuePlacement placement, {
    required PlaybackQueueEditTarget target,
  }) async {
    if (queueEditTarget != target) return PlaybackQueueEditResult.stale;
    queueEdits.add((song, placement));
    return PlaybackQueueEditResult.changed;
  }

  @override
  Object? get heldSeekSource => holdSeekable ? _source : null;

  @override
  Future<bool> seekHeld(
    Object source,
    Duration step, {
    required bool Function() stillRequested,
  }) async {
    if (!identical(source, heldSeekSource) || !stillRequested()) return false;
    heldSeekSteps.add(step);
    return true;
  }

  Duration? lastSeek;
  int playCalls = 0;
  int pauseCalls = 0;
  int nextCalls = 0;
  int previousCalls = 0;
  double _volume = 1;
  final _volumes = StreamController<double>.broadcast();
  @override
  double get volume => _volume;
  @override
  Stream<double> get volumeStream => _volumes.stream;
  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    _volumes.add(volume);
  }

  @override
  Future<void> skipToPrevious() async {
    previousCalls++;
  }

  @override
  Future<void> play() async {
    playCalls++;
    playbackState.add(playbackState.value.copyWith(playing: true));
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    playbackState.add(playbackState.value.copyWith(playing: false));
  }

  @override
  Future<void> skipToNext() async {
    nextCalls++;
  }

  @override
  Future<void> seek(Duration position) async {
    lastSeek = position;
  }

  Future<void> close() async {
    await mediaItem.close();
    await playbackState.close();
    await _volumes.close();
    await _quality.close();
    await _issues.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Original sample lyric, with word times to exercise the real lyric painter.
class UiLyricsRepository extends Fake implements LyricsRepository {
  static const _sample = [
    '把窗打开，让风进来',
    '水面把余晖一点点收藏',
    '远处传来火车的声响',
    '没有急着追上谁的方向',
    '路灯在身后渐渐亮起',
    '山和海之间，还留着一小段路',
    '原来慢一点，也可以到达',
    '等到夜色落下来，再说声晚安',
    '远方只是地图上的一个名字',
    '而我听得见身旁的呼吸',
    '愿那些没说出口的话',
    '也能在风里找到归处',
  ];

  @override
  Future<LyricDocument?> load(Song song, {bool forceRefresh = false}) async =>
      LyricDocument(
        format: LyricFormat.krc,
        offsetMs: 0,
        lines: List.generate(_sample.length, (index) {
          final text = _sample[index];
          final runes = text.runes.toList(growable: false);
          final pace = 4300 ~/ runes.length;
          return LyricLine(
            startMs: index * 5000,
            durationMs: 5000,
            text: text,
            words: [
              for (var i = 0; i < runes.length; i++)
                LyricWord(
                  startMs: i * pace,
                  durationMs: pace,
                  text: String.fromCharCode(runes[i]),
                ),
            ],
          );
        }),
      );
}

Widget playerUiScope({
  required PlayerUiHandler handler,
  required Widget child,
}) => ProviderScope(
  overrides: [
    audioHandlerProvider.overrideWithValue(handler),
    libraryReadyProvider.overrideWithValue(false),
    songIsFavoriteProvider.overrideWith((ref, id) => const AsyncData(false)),
    lyricsRepositoryProvider.overrideWithValue(UiLyricsRepository()),
  ],
  child: child,
);

Widget playerUiApp({
  required PlayerUiHandler handler,
  required Widget home,
  bool reduceMotion = false,
  double textScale = 1,
}) => playerUiScope(
  handler: handler,
  child: MaterialApp(
    theme: buildKgTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: home,
  ),
);
