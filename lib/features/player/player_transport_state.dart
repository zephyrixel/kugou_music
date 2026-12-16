import 'package:audio_service/audio_service.dart';

/// The progress indicator does not disable playback commands.
class PlayerTransportState {
  PlayerTransportState(PlaybackState state)
    : buffering =
          state.processingState == AudioProcessingState.buffering ||
          state.processingState == AudioProcessingState.loading,
      playing = state.playing;

  final bool buffering;
  final bool playing;

  bool get pauseAction => playing || buffering;
  String get actionLabel => pauseAction ? '暂停' : '播放';
}
