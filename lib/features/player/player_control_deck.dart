import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/add_to_playlist_button.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';
import 'package:kgmusic/features/downloads/download_prompt.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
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
  final MediaItem item;
  final Song? song;
  final PlayerPane pane;
  final ValueChanged<PlayerPane> onPaneChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (pane == PlayerPane.artwork)
        PlayerTrackHeading(
          handler: handler,
          item: item,
          song: song,
          compact: compact,
        ),
      RepaintBoundary(
        child: PlaybackProgressBar(
          key: ValueKey(item.id),
          durationStream: handler.durationStream,
          positionStream: handler.positionStream,
          bufferedPositionStream: handler.bufferedPositionStream,
          initialDuration: item.duration,
          initialPosition: handler.position,
          initialBufferedPosition: handler.playbackState.value.bufferedPosition,
          compactTrack: true,
          onSeek: (position) async {
            if (handler.mediaItem.value?.id == item.id) {
              await handler.seek(position);
            }
          },
        ),
      ),
      SizedBox(height: compact ? 12 : 22),
      PlayerPlaybackControls(handler: handler, compact: compact),
      SizedBox(height: compact ? 6 : 22),
      PlayerVolumeSlider(handler: handler),
      SizedBox(height: compact ? 3 : 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _PaneButton(
            tooltip: '歌词',
            icon: Icons.lyrics_outlined,
            active: pane == PlayerPane.lyrics,
            onPressed: () => _toggle(PlayerPane.lyrics),
          ),
          if (song case final playable?)
            PlayerQualitySelector(
              handler: handler,
              song: playable,
              iconOnly: true,
            ),
          _PaneButton(
            tooltip: '播放队列',
            icon: Icons.format_list_bulleted_rounded,
            active: pane == PlayerPane.queue,
            onPressed: () => _toggle(PlayerPane.queue),
          ),
        ],
      ),
    ],
  );

  void _toggle(PlayerPane next) =>
      onPaneChanged(pane == next ? PlayerPane.artwork : next);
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
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return IconButton(
      tooltip: tooltip,
      isSelected: active,
      style: IconButton.styleFrom(
        foregroundColor: active ? colors.background : colors.textMuted,
        backgroundColor: active ? colors.textMuted : Colors.transparent,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

/// The same title and actions stay available when showing cover, lyrics or
/// play-next. The presentation follows the committed media item only.
class PlayerTrackHeading extends ConsumerWidget {
  const PlayerTrackHeading({
    super.key,
    required this.handler,
    required this.item,
    required this.song,
    required this.compact,
    this.leading,
  });

  final MusicAudioHandler handler;
  final MediaItem item;
  final Song? song;
  final bool compact;
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KgColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
    return Row(
      children: [
        if (leading case final artwork?) ...[
          artwork,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: TrackSwipe(
            onPrevious: handler.skipToPrevious,
            onNext: handler.skipToNext,
            child: KgStateTransition(
              duration: KgMotion.resolve(context, KgMotion.medium),
              child: Column(
                key: ValueKey(item.id),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: largeText ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 18 : 24,
                      height: 1.15,
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.artist ?? '未知歌手',
                    maxLines: largeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 14 : 19,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (song case final playable?) ...[
          SongFavoriteButton(
            song: playable,
            compact: true,
            activeIcon: Icons.star_rounded,
            inactiveIcon: Icons.star_border_rounded,
          ),
          KgGlassMenuButton<_SongAction>(
            key: const ValueKey('player-song-menu'),
            tooltip: '更多播放操作',
            onSelected: (action) async {
              if (action == _SongAction.playlist) {
                await showAddToPlaylist(context, ref, playable);
              } else if (action == _SongAction.download) {
                await showDownloadPrompt(
                  context,
                  ref,
                  title: playable.title,
                  songs: () async => [playable],
                );
              } else {
                try {
                  await handler.dislikeCurrent();
                } catch (_) {
                  if (context.mounted) showAppError(context, '操作失败，请重试');
                }
              }
            },
            itemBuilder: (_) => [
              KgGlassMenuItem(
                value: _SongAction.playlist,
                enabled: ref.read(libraryReadyProvider),
                label: '添加到歌单',
                icon: Icons.playlist_add_rounded,
              ),
              if (ref.read(downloadManagerProvider) != null)
                const KgGlassMenuItem(
                  value: _SongAction.download,
                  label: '下载歌曲',
                  icon: Icons.file_download_outlined,
                ),
              if (handler.isRecommendationQueue)
                const KgGlassMenuItem(
                  value: _SongAction.dislike,
                  label: '不感兴趣',
                  icon: Icons.thumb_down_off_alt_rounded,
                ),
            ],
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ],
    );
  }
}

enum _SongAction { playlist, download, dislike }
