import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

/// Start an item. The playback owner reports recoverable issues in the player.
Future<void> playSong(
  BuildContext context,
  WidgetRef ref,
  Song song, {
  List<Song>? queue,
  PlaybackQueueRequest? queueRequest,
  PlaybackOrder? startOrder,
}) async {
  final handler = ref.read(audioHandlerProvider);
  try {
    await handler.playSong(
      song,
      queueSongs: queue,
      queueRequest: queueRequest,
      startOrder: startOrder,
    );
  } catch (_) {
    if (context.mounted && handler.playbackIssue?.song.id != song.id) {
      showAppError(context, '暂时无法播放这首歌曲，请稍后重试');
    }
  }
}
