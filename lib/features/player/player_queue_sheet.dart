import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/features/player/queue_song_picker.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';

Future<void> showPlayerQueueSheet(
  BuildContext context,
  MusicAudioHandler handler,
) => showKgModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.77,
    child: PlayerQueuePanel(handler: handler),
  ),
);

class PlayerQueuePanel extends ConsumerStatefulWidget {
  const PlayerQueuePanel({
    super.key,
    required this.handler,
    this.inline = false,
  });

  final MusicAudioHandler handler;
  final bool inline;

  @override
  ConsumerState<PlayerQueuePanel> createState() => _PlayerQueuePanelState();
}

class _PlayerQueuePanelState extends ConsumerState<PlayerQueuePanel> {
  bool _history = false;

  @override
  Widget build(BuildContext context) {
    final handler = widget.handler;
    return StreamBuilder<PlaybackQueueState?>(
      stream: handler.queueStateStream,
      initialData: handler.queueState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state == null) {
          return KgEmptyView(
            '当前没有播放队列',
            action: _addSongsButton(context, handler),
          );
        }
        return Column(
          children: [
            _QueueHeader(
              state: state,
              handler: handler,
              inline: widget.inline,
              history: _history,
              onToggleHistory: () => setState(() => _history = !_history),
            ),
            Expanded(
              child: _history
                  ? const _QueueHistory()
                  : _QueueSongs(
                      handler: handler,
                      state: state,
                      inline: widget.inline,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _QueueHeader extends StatelessWidget {
  const _QueueHeader({
    required this.state,
    required this.handler,
    required this.inline,
    required this.history,
    required this.onToggleHistory,
  });

  final PlaybackQueueState state;
  final MusicAudioHandler handler;
  final bool inline;
  final bool history;
  final VoidCallback onToggleHistory;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (inline && !history)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              children: [
                _QueueMode(
                  icon: Icons.shuffle_rounded,
                  tooltip: '随机播放',
                  selected: state.order == PlaybackOrder.shuffle,
                  onTap: () => handler.setPlaybackOrder(
                    state.order == PlaybackOrder.shuffle
                        ? PlaybackOrder.sequential
                        : PlaybackOrder.shuffle,
                  ),
                ),
                _QueueMode(
                  icon: state.order == PlaybackOrder.repeatOne
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  tooltip: switch (state.order) {
                    PlaybackOrder.repeatOne => '单曲循环',
                    PlaybackOrder.repeatAll => '列表循环',
                    _ => '循环播放',
                  },
                  selected:
                      state.order == PlaybackOrder.repeatAll ||
                      state.order == PlaybackOrder.repeatOne,
                  onTap: () => handler.setPlaybackOrder(switch (state.order) {
                    PlaybackOrder.repeatAll => PlaybackOrder.repeatOne,
                    PlaybackOrder.repeatOne => PlaybackOrder.sequential,
                    _ => PlaybackOrder.repeatAll,
                  }),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Text(
                history
                    ? '最近播放'
                    : inline
                    ? '待播清单'
                    : '播放队列',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (!inline && !history)
              KgGlassMenuButton<PlaybackOrder>(
                tooltip: '播放顺序',
                initialValue: state.order,
                onSelected: handler.setPlaybackOrder,
                itemBuilder: (_) => [
                  for (final order in PlaybackOrder.values)
                    KgGlassMenuItem(value: order, label: order.label),
                ],
                icon: const Icon(Icons.repeat_rounded),
              ),
            IconButton(
              tooltip: history ? '返回播放队列' : '最近播放',
              onPressed: onToggleHistory,
              icon: Icon(
                history
                    ? Icons.format_list_bulleted_rounded
                    : Icons.history_rounded,
              ),
            ),
            if (!history &&
                handler.supportsQueuePlacement(PlaybackQueuePlacement.end))
              IconButton(
                tooltip: '添加歌曲',
                onPressed: () => showQueueSongPicker(context, handler),
                icon: const Icon(Icons.add_rounded),
              ),
            if (!history)
              IconButton(
                tooltip: '清空待播',
                onPressed: state.songs.length > state.currentIndex + 1
                    ? handler.clearUpcoming
                    : null,
                icon: const Icon(Icons.clear_all_rounded),
              ),
          ],
        ),
        if (!history && state.error != null)
          Text(
            '更多歌曲加载失败，请稍后重试',
            style: TextStyle(color: KgColors.of(context).warning, fontSize: 12),
          ),
      ],
    ),
  );
}

class _QueueMode extends StatelessWidget {
  const _QueueMode({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return IconButton(
      tooltip: tooltip,
      isSelected: selected,
      style: IconButton.styleFrom(
        foregroundColor: selected ? colors.background : colors.textPrimary,
        backgroundColor: selected ? colors.textMuted : colors.borderSubtle,
        minimumSize: const Size(72, 38),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const StadiumBorder(),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 20),
    );
  }
}

class _QueueSongs extends StatelessWidget {
  const _QueueSongs({
    required this.handler,
    required this.state,
    required this.inline,
  });

  final MusicAudioHandler handler;
  final PlaybackQueueState state;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final start = inline
        ? (state.currentIndex + 1).clamp(0, state.songs.length)
        : 0;
    final count = state.songs.length - start;
    if (count == 0 && !state.hasMore && !state.loadingMore) {
      return const Center(child: Text('没有更多待播歌曲'));
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
      buildDefaultDragHandles: false,
      footer: state.hasMore || state.loadingMore
          ? TextButton.icon(
              onPressed: state.loadingMore
                  ? null
                  : () async {
                      try {
                        await handler.loadMoreQueue();
                      } catch (_) {
                        // The inline queue state already displays this error.
                      }
                    },
              icon: state.loadingMore
                  ? const KgBusyIndicator(size: 16)
                  : const Icon(Icons.expand_more_rounded),
              label: Text(state.loadingMore ? '正在加载' : '加载更多歌曲'),
            )
          : null,
      itemCount: count,
      onReorderItem: (from, to) =>
          handler.moveQueueItem(start + from, start + to + (to > from ? 1 : 0)),
      itemBuilder: (context, index) {
        final position = start + index;
        final song = state.songs[position];
        final current = position == state.currentIndex;
        final key = ValueKey('${song.id}:$position');
        if (current) {
          return StreamBuilder<PlaybackState>(
            key: key,
            stream: handler.playbackState,
            initialData: handler.playbackState.value,
            builder: (context, snapshot) => SongTile(
              song: song,
              onTap: playerCommand(
                handler,
                () => handler.skipToQueueItem(position),
              ),
              playback: snapshot.data?.playing == true
                  ? SongTilePlayback.playing
                  : SongTilePlayback.paused,
              trailing: const Icon(Icons.graphic_eq_rounded),
            ),
          );
        }
        return SongTile(
          key: key,
          song: song,
          onTap: playerCommand(
            handler,
            () => handler.skipToQueueItem(position),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KgGlassMenuButton<_QueueAction>(
                tooltip: '待播歌曲操作',
                onSelected: (action) {
                  final latest = handler.queueState;
                  if (latest == null ||
                      position >= latest.songs.length ||
                      latest.songs[position].id != song.id) {
                    return;
                  }
                  switch (action) {
                    case _QueueAction.up:
                      handler.moveQueueItem(position, position - 1);
                    case _QueueAction.down:
                      handler.moveQueueItem(position, position + 2);
                    case _QueueAction.remove:
                      handler.removeQueueItemAt(position);
                  }
                },
                itemBuilder: (_) => [
                  KgGlassMenuItem(
                    value: _QueueAction.up,
                    enabled: index > 0,
                    label: '向上移',
                    icon: Icons.arrow_upward_rounded,
                  ),
                  KgGlassMenuItem(
                    value: _QueueAction.down,
                    enabled: index < count - 1,
                    label: '向下移',
                    icon: Icons.arrow_downward_rounded,
                  ),
                  const KgGlassMenuItem(
                    value: _QueueAction.remove,
                    label: '从队列移除',
                    icon: Icons.remove_circle_outline_rounded,
                    destructive: true,
                    startsGroup: true,
                  ),
                ],
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Tooltip(
                  message: '拖动排序',
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(Icons.drag_handle_rounded, size: 20),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget? _addSongsButton(BuildContext context, MusicAudioHandler handler) =>
    handler.supportsQueuePlacement(PlaybackQueuePlacement.end)
    ? TextButton.icon(
        onPressed: () => showQueueSongPicker(context, handler),
        icon: const Icon(Icons.add_rounded),
        label: const Text('添加歌曲'),
      )
    : null;

enum _QueueAction { up, down, remove }

class _QueueHistory extends ConsumerWidget {
  const _QueueHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(historyEntriesProvider)
      .when(
        loading: () => const KgLoadingView(label: '正在读取播放记录'),
        error: (_, _) => const Center(child: Text('暂时无法读取播放记录')),
        data: (entries) {
          final songs = entries
              .take(50)
              .map((entry) => entry.song)
              .toList(growable: false);
          if (songs.isEmpty) return const Center(child: Text('还没有播放记录'));
          return ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) => SongTile(
              song: songs[index],
              onTap: () => playSong(
                context,
                ref,
                songs[index],
                queueRequest: PlaybackQueueRequest.snapshot(
                  title: '最近播放',
                  songs: songs,
                  kind: PlaybackQueueOriginKind.history,
                ),
              ),
            ),
          );
        },
      );
}
