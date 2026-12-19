import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/core/widgets/add_to_playlist_button.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';
import 'package:kgmusic/features/downloads/song_download_actions.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
import 'package:kgmusic/features/player/player_metadata_swap.dart';
import 'package:kgmusic/features/player/player_media_builder.dart';
import 'package:kgmusic/features/player/player_pane.dart';
import 'package:kgmusic/features/player/player_playback_controls.dart';
import 'package:kgmusic/features/player/player_quality_selector.dart';
import 'package:kgmusic/features/player/track_swipe.dart';

class PlayerControlDeck extends StatelessWidget {
  const PlayerControlDeck({
    super.key,
    required this.handler,
    required this.item,
    required this.song,
    required this.pane,
    required this.onPaneChanged,
    required this.compact,
  });

  final MusicAudioHandler handler;
  final MediaItem? item;
  final Song? song;
  final PlayerPane pane;
  final ValueChanged<PlayerPane> onPaneChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final preparing = item == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            primary: false,
            physics: const _OverflowScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  child: PlaybackProgressBar(
                    key: ValueKey(item?.id),
                    durationStream: preparing ? null : handler.durationStream,
                    positionStream: preparing ? null : handler.positionStream,
                    bufferedPositionStream: preparing
                        ? null
                        : handler.bufferedPositionStream,
                    initialDuration: item?.duration,
                    initialPosition: preparing
                        ? Duration.zero
                        : handler.position,
                    initialBufferedPosition: preparing
                        ? Duration.zero
                        : handler.playbackState.value.bufferedPosition,
                    compactTrack: true,
                    placeholder: preparing,
                    status: preparing
                        ? null
                        : PlayerBufferingNotice(handler: handler),
                    onSeek: (position) async {
                      if (item != null &&
                          handler.mediaItem.value?.id == item.id) {
                        await handler.seek(position);
                      }
                    },
                  ),
                ),
                SizedBox(height: compact ? 12 : 22),
                PlayerPlaybackControls(
                  handler: handler,
                  compact: compact,
                  preparing: preparing,
                ),
                SizedBox(height: compact ? 6 : 22),
                PlayerVolumeSlider(handler: handler),
              ],
            ),
          ),
        ),
        SizedBox(height: compact ? 3 : 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _PaneButton(
              tooltip: '歌词',
              icon: CupertinoIcons.quote_bubble,
              active: pane == PlayerPane.lyrics,
              onPressed: preparing ? null : () => _toggle(PlayerPane.lyrics),
            ),
            if (song case final playable?)
              PlayerQualitySelector(
                handler: handler,
                song: playable,
                iconOnly: true,
              ),
            _PaneButton(
              tooltip: '播放队列',
              icon: CupertinoIcons.list_bullet,
              active: pane == PlayerPane.queue,
              onPressed: preparing ? null : () => _toggle(PlayerPane.queue),
            ),
          ],
        ),
      ],
    );
  }

  void _toggle(PlayerPane next) =>
      onPaneChanged(pane == next ? PlayerPane.artwork : next);
}

/// Do not inherit the app's pull-to-refresh elasticity on a viewport with
/// nothing to scroll. Leave the platform's behavior unchanged when it overflows.
class _OverflowScrollPhysics extends ScrollPhysics {
  const _OverflowScrollPhysics({super.parent});

  @override
  _OverflowScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _OverflowScrollPhysics(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      position.maxScrollExtent > position.minScrollExtent &&
      super.shouldAcceptUserOffset(position);
}

class _PaneButton extends StatelessWidget {
  const _PaneButton({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return KgGlassAction.icon(
      kind: KgGlassActionKind.plain,
      tooltip: tooltip,
      isSelected: active,
      foregroundColor: active ? colors.background : colors.textMuted,
      backgroundColor: active ? colors.textMuted : Colors.transparent,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

/// The same title and actions stay available when showing cover, lyrics or
/// play-next. A first load reserves the same text geometry as a committed item.
class PlayerTrackHeading extends ConsumerWidget {
  const PlayerTrackHeading({
    super.key,
    required this.handler,
    required this.item,
    required this.song,
    required this.compact,
    this.leading,
    this.issue,
  });

  final MusicAudioHandler handler;
  final MediaItem? item;
  final Song? song;
  final bool compact;
  final Widget? leading;
  final PlaybackIssue? issue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = this.item;
    final colors = KgColors.of(context);
    final playable = song;
    final issue = this.issue;
    final downloadActions = playable == null
        ? const <KgGlassMenuItem<Enum>>[]
        : songDownloadActions(ref, playable);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    return Row(
      children: [
        if (leading case final artwork?) ...[
          artwork,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: IgnorePointer(
            ignoring: item == null,
            child: TrackSwipe(
              onPrevious: playerCommand(handler, handler.skipToPrevious),
              onNext: playerCommand(handler, handler.skipToNext),
              child: PlayerMetadataSwap(
                child: Column(
                  key: ValueKey(item?.id),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: item == null,
                      child: Text(
                        item?.title ?? playerLoadingTitle,
                        maxLines: largeText ? 3 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 18 : 24,
                          height: 1.15,
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    ExcludeSemantics(
                      excluding: item == null,
                      child: Text(
                        item == null ? ' ' : (item.artist ?? '未知歌手'),
                        maxLines: largeText ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 14 : 19,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (playable != null)
          SongFavoriteButton(
            song: playable,
            compact: true,
            activeIcon: Icons.star_rounded,
            inactiveIcon: Icons.star_border_rounded,
          ),
        if (item != null)
          KgGlassMenuButton<Object>(
            key: const ValueKey('player-song-menu'),
            tooltip: '更多播放操作',
            onSelected: (action) async {
              if (action case final PlaybackIssue failure) {
                await handler.retryPlaybackIssue(failure);
              } else if (playable != null) {
                if (action case SongDownloadAction download) {
                  await runSongDownloadAction(context, ref, playable, download);
                } else if (action == _SongAction.playlist) {
                  await showAddToPlaylist(context, ref, playable);
                } else if (action == _SongAction.dislike) {
                  try {
                    await handler.dislikeCurrent();
                  } catch (_) {
                    if (context.mounted) showAppError(context, '操作失败，请重试');
                  }
                }
              }
            },
            itemBuilder: (_) => [
              if (issue != null && issue.canRetry)
                KgGlassMenuItem(
                  value: issue,
                  label: '重试《${issue.song.title}》',
                  icon: Icons.refresh_rounded,
                ),
              if (playable != null) ...[
                KgGlassMenuItem(
                  startsGroup: issue?.canRetry ?? false,
                  value: _SongAction.playlist,
                  enabled: ref.read(libraryReadyProvider),
                  label: '添加到歌单',
                  icon: Icons.playlist_add_rounded,
                ),
                ...downloadActions,
                if (handler.isRecommendationQueue)
                  const KgGlassMenuItem(
                    startsGroup: true,
                    value: _SongAction.dislike,
                    label: '不感兴趣',
                    icon: Icons.thumb_down_off_alt_rounded,
                  ),
              ],
            ],
            icon: const Icon(Icons.more_horiz_rounded),
          ),
      ],
    );
  }
}

enum _SongAction { playlist, dislike }
