import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/features/player/queue_song_picker.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

const _inlineInset = 26.0;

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

class PlayerQueuePanel extends StatefulWidget {
  const PlayerQueuePanel({
    super.key,
    required this.handler,
    this.inline = false,
  });

  final MusicAudioHandler handler;
  final bool inline;

  @override
  State<PlayerQueuePanel> createState() => _PlayerQueuePanelState();
}

class _PlayerQueuePanelState extends State<PlayerQueuePanel> {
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
    padding: EdgeInsets.symmetric(horizontal: inline ? _inlineInset : 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (inline && !history)
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _QueueMode(
                      icon: CupertinoIcons.shuffle,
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
                          ? CupertinoIcons.repeat_1
                          : CupertinoIcons.repeat,
                      tooltip: switch (state.order) {
                        PlaybackOrder.repeatOne => '单曲循环',
                        PlaybackOrder.repeatAll => '列表循环',
                        _ => '循环播放',
                      },
                      selected:
                          state.order == PlaybackOrder.repeatAll ||
                          state.order == PlaybackOrder.repeatOne,
                      onTap: () =>
                          handler.setPlaybackOrder(switch (state.order) {
                            PlaybackOrder.repeatAll => PlaybackOrder.repeatOne,
                            PlaybackOrder.repeatOne => PlaybackOrder.sequential,
                            _ => PlaybackOrder.repeatAll,
                          }),
                    ),
                  ],
                ),
              ),
              _QueueTextAction(label: '最近播放', onPressed: onToggleHistory),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  history
                      ? '最近播放'
                      : inline
                      ? '待播清单'
                      : '播放队列',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: inline
                      ? const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        )
                      : Theme.of(context).textTheme.titleLarge,
                ),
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
            if (inline)
              _QueueTextAction(
                label: history ? '返回队列' : '清空',
                onPressed: history
                    ? onToggleHistory
                    : state.songs.length > state.currentIndex + 1
                    ? handler.clearUpcoming
                    : null,
              )
            else
              KgGlassAction.icon(
                tooltip: history ? '返回播放队列' : '最近播放',
                onPressed: onToggleHistory,
                icon: Icon(
                  history
                      ? Icons.format_list_bulleted_rounded
                      : Icons.history_rounded,
                ),
              ),
            if (!inline &&
                !history &&
                handler.supportsQueuePlacement(PlaybackQueuePlacement.end))
              KgGlassAction.icon(
                tooltip: '添加歌曲',
                onPressed: () => showQueueSongPicker(context, handler),
                icon: const Icon(Icons.add_rounded),
              ),
            if (!inline && !history)
              KgGlassAction.icon(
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

class _QueueTextAction extends StatelessWidget {
  const _QueueTextAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => KgGlassAction(
    foregroundColor: KgColors.of(context).textMuted,
    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    padding: const EdgeInsetsDirectional.only(start: 8),
    onPressed: onPressed,
    child: Text(label),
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
    return KgGlassAction.icon(
      kind: KgGlassActionKind.plain,
      tooltip: tooltip,
      isSelected: selected,
      foregroundColor: selected ? colors.background : colors.textPrimary,
      backgroundColor: selected ? colors.textMuted : colors.borderSubtle,
      minimumSize: const Size(68, 44),
      padding: EdgeInsets.zero,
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
    final addSongs =
        inline && handler.supportsQueuePlacement(PlaybackQueuePlacement.end);
    final noSongs = count == 0 && !state.hasMore && !state.loadingMore;
    const empty = Text('没有更多待播歌曲');
    if (noSongs && !addSongs) return const Center(child: empty);
    final editTarget = handler.queueEditTarget;
    final colors = KgColors.of(context);
    final list = ReorderableListView.builder(
      padding: inline
          ? const EdgeInsets.fromLTRB(_inlineInset, 0, _inlineInset, 8)
          : const EdgeInsets.fromLTRB(12, 2, 12, 12),
      buildDefaultDragHandles: false,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (noSongs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(child: empty),
            ),
          if (state.hasMore || state.loadingMore)
            KgGlassAction.icon(
              onPressed: state.loadingMore ? null : _loadMore,
              icon: state.loadingMore
                  ? const KgBusyIndicator(size: 16)
                  : const Icon(Icons.expand_more_rounded),
              label: Text(state.loadingMore ? '正在加载' : '加载更多歌曲'),
            ),
          if (addSongs)
            glass.GlassListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  color: colors.borderSubtle,
                ),
                child: const SizedBox.square(
                  dimension: 44,
                  child: Icon(CupertinoIcons.plus, size: 20),
                ),
              ),
              title: const Text('添加歌曲'),
              titleStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontSize: 15,
              ),
              onTap: () => showQueueSongPicker(context, handler),
            ),
        ],
      ),
      itemCount: count,
      onReorderItem: (from, to) {
        if (handler.queueEditTarget != editTarget) return;
        handler.moveQueueItem(start + from, start + to + (to > from ? 1 : 0));
      },
      itemBuilder: (context, index) {
        final position = start + index;
        final song = state.songs[position];
        final key = ValueKey((song.id, position));
        final play = playerCommand(
          handler,
          () => handler.skipToQueueItem(position),
        );
        if (position == state.currentIndex) {
          return StreamBuilder<PlaybackState>(
            key: key,
            stream: handler.playbackState,
            initialData: handler.playbackState.value,
            builder: (context, snapshot) => SongTile(
              song: song,
              onTap: play,
              playback: snapshot.data?.playing == true
                  ? SongTilePlayback.playing
                  : SongTilePlayback.paused,
              trailing: const Icon(Icons.graphic_eq_rounded),
            ),
          );
        }
        void select(_QueueAction action) {
          final latest = handler.queueState;
          if (latest == null ||
              handler.queueEditTarget != editTarget ||
              position >= latest.songs.length ||
              latest.songs[position].id != song.id ||
              (inline && position <= latest.currentIndex)) {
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
        }

        final canMoveUp = index > 0;
        final canMoveDown = index < count - 1;
        final drag = ReorderableDragStartListener(
          index: index,
          child: Tooltip(
            message: '拖动排序',
            child: SizedBox.square(
              dimension: inline ? 44 : 48,
              child: Icon(
                inline
                    ? CupertinoIcons.line_horizontal_3
                    : Icons.drag_handle_rounded,
                size: inline ? 18 : 20,
                color: inline ? colors.textMuted : null,
              ),
            ),
          ),
        );
        if (inline) {
          return _InlineQueueTrack(
            key: key,
            song: song,
            drag: drag,
            onTap: play,
            onAction: select,
            canMoveUp: canMoveUp,
            canMoveDown: canMoveDown,
          );
        }
        return SongTile(
          key: key,
          song: song,
          onTap: play,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KgGlassMenuButton<_QueueAction>(
                tooltip: '待播歌曲操作',
                onSelected: select,
                itemBuilder: (_) => _queueActions(canMoveUp, canMoveDown),
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
              ),
              drag,
            ],
          ),
        );
      },
    );
    return inline ? glass.GlassSwipeActionScope(child: list) : list;
  }

  Future<void> _loadMore() async {
    try {
      await handler.loadMoreQueue();
    } catch (_) {
      // The inline queue state already displays this error.
    }
  }
}

class _InlineQueueTrack extends StatelessWidget {
  const _InlineQueueTrack({
    super.key,
    required this.song,
    required this.drag,
    required this.onTap,
    required this.onAction,
    required this.canMoveUp,
    required this.canMoveDown,
  });

  final Song song;
  final Widget drag;
  final VoidCallback onTap;
  final ValueChanged<_QueueAction> onAction;
  final bool canMoveUp;
  final bool canMoveDown;

  Future<void> _showActions(BuildContext context) async {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final selection = await showKgGlassMenu(
      context,
      items: _queueActions(canMoveUp, canMoveDown),
      globalAnchor: box.localToGlobal(Offset.zero) & box.size,
    );
    if (context.mounted && selection != null) onAction(selection);
  }

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final text = Theme.of(context).textTheme;
    void showActions() => _showActions(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.contextMenu): showActions,
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): showActions,
      },
      child: GestureDetector(
        onSecondaryTap: showActions,
        child: glass.GlassListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 5),
          leading: SongArtwork(
            url: song.artworkUrl,
            cacheId: 'song:${song.id}',
            size: 44,
            radius: 7,
          ),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          titleStyle: text.bodyMedium?.copyWith(
            color: colors.textPrimary,
            fontSize: 15,
          ),
          subtitle: Text(
            song.artistLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitleStyle: text.bodySmall?.copyWith(
            color: colors.textMuted,
            fontSize: 13,
          ),
          trailing: drag,
          onTap: onTap,
          onLongPress: showActions,
          allowsFullSwipe: false,
          trailingSwipeActions: [
            glass.GlassSwipeAction(
              icon: const Icon(CupertinoIcons.minus_circle_fill),
              semanticLabel: '从队列移除',
              isDestructive: true,
              onTap: () => onAction(_QueueAction.remove),
            ),
          ],
        ),
      ),
    );
  }
}

List<KgGlassMenuItem<_QueueAction>> _queueActions(bool up, bool down) => [
  KgGlassMenuItem(
    value: _QueueAction.up,
    enabled: up,
    label: '向上移',
    icon: CupertinoIcons.arrow_up,
  ),
  KgGlassMenuItem(
    value: _QueueAction.down,
    enabled: down,
    label: '向下移',
    icon: CupertinoIcons.arrow_down,
  ),
  const KgGlassMenuItem(
    value: _QueueAction.remove,
    label: '从队列移除',
    icon: CupertinoIcons.minus_circle,
    destructive: true,
    startsGroup: true,
  ),
];

Widget? _addSongsButton(BuildContext context, MusicAudioHandler handler) =>
    handler.supportsQueuePlacement(PlaybackQueuePlacement.end)
    ? KgGlassAction.icon(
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
