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
  final Widget Function(BuildContext context, MediaItem? item, bool preparing)
  builder;

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
    stream: handler.mediaItem,
    initialData: handler.mediaItem.value,
    builder: (context, snapshot) {
      if (snapshot.data case final item?) return builder(context, item, false);
      return StreamBuilder<PlaybackQualityState>(
        stream: handler.qualityStateStream,
        initialData: handler.qualityState,
        builder: (context, request) =>
            builder(context, null, request.data?.switching ?? false),
      );
    },
  );
}

const playerLoadingTitle = '正在加载…';
