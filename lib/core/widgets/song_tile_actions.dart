import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/add_to_playlist_button.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';
import 'package:kgmusic/features/downloads/download_prompt.dart';

enum _SongAction { favorite, addToPlaylist, download, remove }

/// One command definition for the overflow control, touch hold, and right-click.
class SongTileActions extends ConsumerWidget {
  const SongTileActions({
    super.key,
    required this.song,
    required this.builder,
    this.onRemove,
  });

  final Song song;
  final Widget Function(Widget more) builder;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(songIsFavoriteProvider(song.id));
    final liked = favorite.value ?? false;
    final ready = ref.watch(libraryReadyProvider);
    final items = [
      KgGlassMenuItem(
        value: _SongAction.favorite,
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
      if (ref.watch(downloadManagerProvider) != null)
        const KgGlassMenuItem(
          value: _SongAction.download,
          label: '下载歌曲',
          icon: Icons.file_download_outlined,
        ),
      if (onRemove != null)
        const KgGlassMenuItem(
          value: _SongAction.remove,
          label: '从当前歌单移除',
          icon: Icons.remove_circle_outline_rounded,
          destructive: true,
        ),
    ];

    Future<void> select(_SongAction action) async {
      switch (action) {
        case _SongAction.favorite:
          await toggleSongFavorite(context, ref, song);
        case _SongAction.addToPlaylist:
          await showAddToPlaylist(context, ref, song);
        case _SongAction.download:
          await showDownloadPrompt(
            context,
            ref,
            title: song.title,
            songs: () async => [song],
          );
        case _SongAction.remove:
          try {
            await onRemove?.call();
          } on PlaylistWriteUnconfirmed catch (error) {
            if (context.mounted) showAppError(context, error.message);
          } catch (_) {
            if (context.mounted) showAppError(context, '未能移除歌曲，请稍后重试');
          }
      }
    }

    Future<void> openAt(Offset point) async {
      final action = await showKgGlassMenu(
        context,
        items: items,
        globalAnchor: Rect.fromCenter(center: point, width: 36, height: 36),
      );
      if (context.mounted && action != null) await select(action);
    }

    return GestureDetector(
      onLongPressStart: (event) => openAt(event.globalPosition),
      onSecondaryTapUp: (event) => openAt(event.globalPosition),
      child: builder(
        SizedBox.square(
          dimension: 48,
          child: KgGlassMenuButton(
            tooltip: '更多操作',
            padding: EdgeInsets.zero,
            iconSize: 20,
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: select,
            itemBuilder: (context) => items,
          ),
        ),
      ),
    );
  }
}
