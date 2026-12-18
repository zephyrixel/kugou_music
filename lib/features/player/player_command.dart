import 'package:kgmusic/core/player/music_audio_handler.dart';

/// Adapt an async player command to a control. The route already renders a
/// reported [PlaybackIssue]; unrelated errors still go to the error boundary.
Future<void> Function() playerCommand(
  MusicAudioHandler handler,
  Future<void> Function() command,
) => () async {
  try {
    await command();
  } catch (error) {
    if (handler.playbackIssue?.reports(error) != true) rethrow;
  }
};
