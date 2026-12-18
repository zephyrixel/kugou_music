import 'package:audio_service/audio_service.dart';

/// The progress indicator does not disable playback commands.
class PlayerTransportState {
  const PlayerTransportState(this.state);

  final PlaybackState state;

  String? get activityLabel => switch (state.processingState) {
    AudioProcessingState.loading => '正在加载音频',
    AudioProcessingState.buffering => '正在缓冲',
    _ => null,
  };
  bool get pauseAction => state.playing || activityLabel != null;
}
