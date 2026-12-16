import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:audio_service/audio_service.dart';

Future<void> showPlayerQueueSheet(
  BuildContext context,
  MusicAudioHandler handler,
) async {
  await showKgModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _PlayerQueueSheet(handler: handler),
  );
}

class _PlayerQueueSheet extends StatelessWidget {
  const _PlayerQueueSheet({required this.handler});

  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: StreamBuilder<PlaybackQueueState?>(
        stream: handler.queueStateStream,
        initialData: handler.queueState,
        builder: (context, snapshot) {
          final state = snapshot.data;
          if (state == null) {
            return const Center(child: Text('当前没有播放队列'));
          }
          return Column(
            children: [
              _QueueHeader(handler: handler, state: state),
              Expanded(
                child: ReorderableListView.builder(
                  proxyDecorator: (child, index, animation) => AnimatedBuilder(
                    animation: animation,
                    child: child,
                    builder: (context, child) {
                      final lift = MediaQuery.disableAnimationsOf(context)
                          ? 0.0
                          : KgMotion.standard.transform(animation.value);
                      return Transform.scale(
                        scale: 1 + 0.015 * lift,
                        child: Material(
                          color: KgColors.of(context).elevatedHigh,
                          elevation: 8 * lift,
                          shadowColor: Colors.black38,
                          borderRadius: BorderRadius.circular(KgRadii.medium),
                          clipBehavior: Clip.antiAlias,
                          child: child,
                        ),
                      );
                    },
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: state.songs.length,
                  onReorderItem: (oldIndex, newIndex) => handler.moveQueueItem(
                    oldIndex,
                    newIndex > oldIndex ? newIndex + 1 : newIndex,
                  ),
                  itemBuilder: (context, index) {
                    final song = state.songs[index];
                    final current = index == state.currentIndex;
                    return _QueueSongRow(
                      key: ValueKey('${song.id}:$index'),
                      handler: handler,
                      state: state,
                      index: index,
                      current: current,
                    );
                  },
                ),
              ),
              if (state.hasMore || state.loadingMore)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: OutlinedButton.icon(
                    onPressed: state.loadingMore ? null : handler.loadMoreQueue,
                    icon: state.loadingMore
                        ? const KgBusyIndicator(size: 16)
                        : const Icon(Icons.expand_more_rounded),
                    label: Text(state.loadingMore ? '正在加载' : '加载更多歌曲'),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _QueueHeader extends StatelessWidget {
  const _QueueHeader({required this.handler, required this.state});

  final MusicAudioHandler handler;
  final PlaybackQueueState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('播放队列', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 3),
                  Text(
                    '${state.songs.length}${state.origin.totalCount == null ? '' : ' / ${state.origin.totalCount}'} 首 · ${state.order.label}',
                    style: TextStyle(color: KgColors.of(context).textMuted),
                  ),
                ],
              ),
            ),
            PopupMenuButton<PlaybackOrder>(
              useRootNavigator: true,
              popUpAnimationStyle: KgMotion.menuStyle(context),
              tooltip: '播放顺序',
              initialValue: state.order,
              onSelected: handler.setPlaybackOrder,
              itemBuilder: (context) => PlaybackOrder.values
                  .map(
                    (order) => PopupMenuItem(
                      value: order,
                      child: Row(
                        children: [
                          Icon(
                            order == state.order
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: order == state.order
                                ? KgColors.of(context).accent
                                : KgColors.of(context).textMuted,
                          ),
                          const SizedBox(width: 10),
                          Flexible(child: Text(order.label)),
                        ],
                      ),
                    ),
                  )
                  .toList(growable: false),
              icon: const Icon(Icons.repeat_rounded),
            ),
            PopupMenuButton<String>(
              useRootNavigator: true,
              popUpAnimationStyle: KgMotion.menuStyle(context),
              tooltip: '队列操作',
              onSelected: (value) {
                if (value == 'clear') handler.clearUpcoming();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'clear', child: Text('清空待播')),
              ],
            ),
          ],
        ),
        if (state.error != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '更多歌曲加载失败，请稍后重试',
              style: TextStyle(
                color: KgColors.of(context).warning,
                fontSize: 12,
              ),
            ),
          ),
      ],
    ),
  );
}

class _QueueSongRow extends StatelessWidget {
  const _QueueSongRow({
    super.key,
    required this.handler,
    required this.state,
    required this.index,
    required this.current,
  });
  final MusicAudioHandler handler;
  final PlaybackQueueState state;
  final int index;
  final bool current;

  @override
  Widget build(BuildContext context) {
    Widget row(bool playing) => SongTile(
      song: state.songs[index],
      onTap: () => handler.skipToQueueItem(index),
      playback: !current
          ? SongTilePlayback.none
          : playing
          ? SongTilePlayback.playing
          : SongTilePlayback.paused,
      trailing: current
          ? SizedBox(
              width: 48,
              child: Icon(
                playing ? Icons.graphic_eq_rounded : Icons.pause_rounded,
                size: 22,
                color: KgColors.of(context).accent,
              ),
            )
          : IconButton(
              tooltip: '移除',
              onPressed: () => handler.removeQueueItemAt(index),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
    );
    if (!current) return row(false);
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      initialData: handler.playbackState.value,
      builder: (context, snapshot) => row(snapshot.data?.playing ?? false),
    );
  }
}
