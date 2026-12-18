import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/queue_song_actions.dart';
import 'package:kgmusic/features/search/song_picker.dart';

Future<void> showQueueSongPicker(
  BuildContext context,
  MusicAudioHandler handler,
) async {
  final target = handler.queueEditTarget;
  final userId = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(authControllerProvider).snapshot.userId;
  await pickSong(
    context,
    userId: userId,
    title: '添加歌曲到队列',
    onSelect: (song) async {
      final result = await handler.insertQueueSong(
        song,
        PlaybackQueuePlacement.end,
        target: target,
      );
      return switch (result) {
        PlaybackQueueEditResult.changed => null,
        PlaybackQueueEditResult.unchanged => '歌曲已在播放队列',
        _ => queueEditError(result),
      };
    },
  );
}
