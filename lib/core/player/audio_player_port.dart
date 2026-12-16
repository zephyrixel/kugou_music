import 'package:just_audio/just_audio.dart';

/// Minimal just_audio surface used by the application player.
abstract interface class AudioPlayerPort {
  Stream<PlaybackEvent> get playbackEventStream;
  Stream<ProcessingState> get processingStateStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<Duration> get bufferedPositionStream;
  Stream<double> get volumeStream;

  PlaybackEvent get playbackEvent;
  ProcessingState get processingState;
  bool get playing;
  Duration get position;
  double get speed;
  double get volume;

  Future<Duration?> setAudioSource(
    AudioSource source, {
    Duration? initialPosition,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> setVolume(double volume);
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioPlayerPort implements AudioPlayerPort {
  JustAudioPlayerPort([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<PlaybackEvent> get playbackEventStream => _player.playbackEventStream;
  @override
  Stream<ProcessingState> get processingStateStream =>
      _player.processingStateStream;
  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;
  @override
  PlaybackEvent get playbackEvent => _player.playbackEvent;
  @override
  ProcessingState get processingState => _player.processingState;
  @override
  bool get playing => _player.playing;
  @override
  Duration get position => _player.position;
  @override
  double get speed => _player.speed;
  @override
  double get volume => _player.volume;
  @override
  Stream<double> get volumeStream => _player.volumeStream;
  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<Duration?> setAudioSource(
    AudioSource source, {
    Duration? initialPosition,
  }) => _player.setAudioSource(source, initialPosition: initialPosition);

  @override
  Future<void> play() => _player.play();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> seek(Duration position) => _player.seek(position);
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}
