import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_back_button.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum _LibraryAction { sync, settings }

class LibraryHeader extends StatelessWidget {
  const LibraryHeader({
    super.key,
    required this.canCreate,
    required this.onCreate,
    required this.syncing,
    required this.onSync,
    this.playlistsOnly = false,
  });

  final bool canCreate;
  final VoidCallback onCreate;
  final bool syncing;
  final VoidCallback onSync;
  final bool playlistsOnly;

  @override
  Widget build(BuildContext context) {
    final title = playlistsOnly ? '歌单' : '资料库';
    final actions = [
      KgGlassPanel(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            KgGlassAction.icon(
              tooltip: '创建歌单',
              onPressed: canCreate ? onCreate : null,
              icon: const Icon(Icons.playlist_add_rounded),
            ),
            KgGlassMenuButton<_LibraryAction>(
              tooltip: '资料库操作',
              onSelected: (action) {
                switch (action) {
                  case _LibraryAction.sync:
                    onSync();
                  case _LibraryAction.settings:
                    context.push('/account/settings');
                }
              },
              itemBuilder: (_) => [
                KgGlassMenuItem(
                  value: _LibraryAction.sync,
                  enabled: !syncing,
                  label: syncing ? '同步中' : '同步音乐库',
                  icon: Icons.sync_rounded,
                ),
                const KgGlassMenuItem(
                  value: _LibraryAction.settings,
                  label: '设置',
                  icon: Icons.settings_outlined,
                ),
              ],
              icon: const Icon(Icons.more_horiz_rounded),
            ),
          ],
        ),
      ),
      if (!playlistsOnly) ...[
        const SizedBox(width: 4),
        const AccountAvatarButton(),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final titleText = TextPainter(
          text: TextSpan(
            text: title,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          textScaler: MediaQuery.textScalerOf(context),
          textDirection: Directionality.of(context),
          maxLines: 1,
        )..layout();
        final inline =
            titleText.width + (playlistsOnly ? 104 : 152) <=
            constraints.maxWidth;
        titleText.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!inline)
              Row(
                children: [
                  if (playlistsOnly) const KgBackButton(),
                  const Spacer(),
                  ...actions,
                ],
              )
            else if (playlistsOnly)
              const KgBackButton(),
            KgPageHeader(
              title: title,
              padding: EdgeInsets.zero,
              actions: inline ? actions : const [],
            ),
          ],
        );
      },
    );
  }
}

class LibraryPinnedPlaylists extends StatelessWidget {
  const LibraryPinnedPlaylists({super.key, required this.playlists});

  final List<Playlist> playlists;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Pinned artwork keeps a consistent grid without including unpinned items.
      final columns = constraints.maxWidth >= 560 ? 4 : 3;
      const gap = 12.0;
      final side = ((constraints.maxWidth - gap * (columns - 1)) / columns)
          .clamp(0.0, 170.0);
      final style = Theme.of(context).textTheme.bodyMedium!.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
      );
      return Wrap(
        spacing: gap,
        runSpacing: 16,
        children: [
          for (final playlist in playlists)
            SizedBox(
              width: side,
              child: GlassButton.custom(
                shape: const LiquidRoundedSuperellipse(
                  borderRadius: KgRadii.small,
                ),
                style: GlassButtonStyle.transparent,
                interactionScale: 1.025,
                stretch: 0.10,
                persistPressOnDrag: false,
                onTap: () => context.push(
                  '/playlist',
                  extra: PlaylistTarget.library(playlist),
                ),
                child: Column(
                  children: [
                    SongArtwork(
                      url: playlist.artworkUrl,
                      cacheId: 'playlist:${playlist.localId}',
                      size: side,
                      radius: KgRadii.small,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      playlist.name,
                      maxLines: MediaQuery.textScalerOf(context).scale(13) > 19
                          ? 2
                          : 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class LibraryCollectionLink extends StatelessWidget {
  const LibraryCollectionLink({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => KgGlassRow(
    minimumHeight: 52,

    contentPadding: const EdgeInsets.symmetric(horizontal: 2),
    leading: Icon(icon, color: KgColors.of(context).textPrimary, size: 23),
    title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: const Icon(Icons.chevron_right_rounded, size: 19),
    onTap: onTap,
  );
}

Future<void> syncLibrary(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(libraryRepositoryProvider).syncNow();
  } catch (_) {
    if (context.mounted) showAppError(context, '音乐库同步失败，请重试');
  }
}
