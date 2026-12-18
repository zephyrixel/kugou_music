import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';

/// Distinguishes a first source request from decoded, committed media. Existing
/// artwork and metadata are never replaced while a new source is being prepared.
class PlayerMediaBuilder extends StatelessWidget {
  const PlayerMediaBuilder({
    super.key,
    required this.handler,
    required this.builder,
  });

  final MusicAudioHandler handler;
  final Widget Function(
    BuildContext context,
    MediaItem? item,
    bool preparing,
    PlaybackIssue? issue,
  )
  builder;

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
    stream: handler.mediaItem,
    initialData: handler.mediaItem.value,
    // Keep this builder mounted before and after the first media item. The
    // streams only invalidate the view; the getters supply one current pair.
    builder: (context, _) => StreamBuilder<PlaybackQualityState>(
      stream: handler.qualityStateStream,
      initialData: handler.qualityState,
      builder: (context, _) => StreamBuilder<PlaybackIssue?>(
        stream: handler.playbackIssueStream,
        initialData: handler.playbackIssue,
        builder: (context, _) {
          final item = handler.mediaItem.value;
          return builder(
            context,
            item,
            item == null && handler.qualityState.switching,
            handler.playbackIssue,
          );
        },
      ),
    ),
  );
}

const playerLoadingTitle = '正在加载…';
