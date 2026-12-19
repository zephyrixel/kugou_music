import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/add_to_playlist_button.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';
import 'package:kgmusic/core/widgets/queue_song_actions.dart';
import 'package:kgmusic/features/downloads/song_download_actions.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum _SongAction { favorite, addToPlaylist, remove }

/// One command definition for the overflow control, touch hold, and right-click.
class SongTileActions extends ConsumerWidget {
  const SongTileActions({
    super.key,
    required this.song,
    required Widget Function(Widget more) builder,
    this.onRemove,
  }) : _rowBuilder = builder,
       _artwork = null;

  const SongTileActions.artwork({
    super.key,
    required this.song,
    required Widget artwork,
    required double artworkRadius,
    required VoidCallback onArtworkTap,
  }) : _artwork = (child: artwork, radius: artworkRadius, onTap: onArtworkTap),
       _rowBuilder = null,
       onRemove = null;

  final Song song;
  final Widget Function(Widget more)? _rowBuilder;
  final ({Widget child, double radius, VoidCallback onTap})? _artwork;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(songIsFavoriteProvider(song.id));
    final liked = favorite.value ?? false;
    final ready = ref.watch(libraryReadyProvider);
    final handler = ref.watch(audioHandlerProvider);
    List<KgGlassMenuItem<Object>> items() => [
      ...queueSongActions(handler, song),
      KgGlassMenuItem(
        value: _SongAction.favorite,
        startsGroup: true,
        enabled: !favorite.isLoading && ready,
        label: liked ? '取消喜欢' : '添加到我喜欢',
        icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      ),
      KgGlassMenuItem(
        value: _SongAction.addToPlaylist,
        enabled: ready,
        label: '添加到歌单',
        icon: Icons.playlist_add_rounded,
      ),
      ...songDownloadActions(ref, song),
      if (onRemove != null)
        KgGlassMenuItem(
          value: _SongAction.remove,
          label: '从当前歌单移除',
          icon: Icons.remove_circle_outline_rounded,
          destructive: true,
          startsGroup: true,
        ),
    ];

    Future<void> select(Object action) async {
      switch (action) {
        case QueueSongAction():
          await runQueueSongAction(context, handler, song, action);
        case SongDownloadAction():
          await runSongDownloadAction(context, ref, song, action);
        case _SongAction.favorite:
          await toggleSongFavorite(context, ref, song);
        case _SongAction.addToPlaylist:
          await showAddToPlaylist(context, ref, song);
        case _SongAction.remove:
          try {
            await onRemove?.call();
          } on PlaylistWriteUnconfirmed catch (error) {
            if (context.mounted) showAppError(context, error.message);
          } catch (_) {
            if (context.mounted) showAppError(context, '未能移除歌曲，请稍后重试');
          }
        default:
          return;
      }
    }

    if (_artwork case (child: final cover, :final radius, :final onTap)) {
      final corners = BorderRadius.circular(radius);
      return kgGlassArtworkMenu(
        context,
        items: items(),
        onSelected: select,
        radius: radius,
        artwork: ClipRSuperellipse(borderRadius: corners, child: cover),
        child: ClipRSuperellipse(
          borderRadius: corners,
          child: GlassButton.custom(
            label: '播放 ${song.title}',
            onTap: onTap,
            style: GlassButtonStyle.transparent,
            shape: LiquidRoundedSuperellipse(borderRadius: radius),
            // Press into the shelf; only the menu may lift above its bounds.
            interactionScale: 0.98,
            stretch: 0.0,
            persistPressOnDrag: false,
            child: ExcludeSemantics(child: cover),
          ),
        ),
      );
    }

    Future<void> openAt(Offset point) async {
      final action = await showKgGlassMenu(
        context,
        items: items(),
        globalAnchor: Rect.fromCenter(center: point, width: 36, height: 36),
      );
      if (context.mounted && action != null) await select(action);
    }

    return GestureDetector(
      onLongPressStart: (event) => openAt(event.globalPosition),
      onSecondaryTapUp: (event) => openAt(event.globalPosition),
      child: _rowBuilder!(
        SizedBox.square(
          dimension: 48,
          child: KgGlassMenuButton(
            tooltip: '更多操作',
            padding: EdgeInsets.zero,
            iconSize: 20,
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: select,
            itemBuilder: (context) => items(),
          ),
        ),
      ),
    );
  }
}
