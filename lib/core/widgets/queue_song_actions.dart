import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

typedef QueueSongAction = ({
  PlaybackQueuePlacement placement,
  PlaybackQueueEditTarget target,
});

Iterable<KgGlassMenuItem<Object>> queueSongActions(
  MusicAudioHandler handler,
  Song song,
) sync* {
  if (handler.mediaItem.value?.id == song.id) return;
  final target = handler.queueEditTarget;
  if (handler.supportsQueuePlacement(PlaybackQueuePlacement.next)) {
    yield KgGlassMenuItem(
      value: (placement: PlaybackQueuePlacement.next, target: target),
      label: '播放下一首',
      icon: Icons.playlist_play_rounded,
    );
  }
  if (handler.supportsQueuePlacement(PlaybackQueuePlacement.end)) {
    yield KgGlassMenuItem(
      value: (placement: PlaybackQueuePlacement.end, target: target),
      label: '加入播放队列',
      icon: Icons.queue_music_rounded,
    );
  }
}

String? queueEditError(PlaybackQueueEditResult result) => switch (result) {
  PlaybackQueueEditResult.busy => '正在切换歌曲，请稍后再试',
  PlaybackQueueEditResult.stale => '播放队列已切换，请重新选择',
  PlaybackQueueEditResult.unsupported => '当前播放模式不支持此操作',
  _ => null,
};

Future<void> runQueueSongAction(
  BuildContext context,
  MusicAudioHandler handler,
  Song song,
  QueueSongAction action,
) async {
  final result = await handler.insertQueueSong(
    song,
    action.placement,
    target: action.target,
  );
  if (!context.mounted) return;
  if (queueEditError(result) case final error?) {
    showAppError(context, error);
  } else {
    showAppMessage(context, switch (result) {
      PlaybackQueueEditResult.changed => '已更新播放队列',
      _ => '歌曲已在播放队列',
    });
  }
}
