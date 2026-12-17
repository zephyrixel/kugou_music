import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';

enum _LibraryAction { sync, settings }

class LibraryHeader extends StatelessWidget {
  const LibraryHeader({
    super.key,
    required this.canCreate,
    required this.onCreate,
    required this.syncing,
    required this.onSync,
  });

  final bool canCreate;
  final VoidCallback onCreate;
  final bool syncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) => KgPageHeader(
    title: '资料库',
    padding: EdgeInsets.zero,
    actions: [
      KgGlass(
        role: KgGlassRole.toolbar,
        interactive: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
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
      const SizedBox(width: 4),
      const AccountAvatarButton(),
    ],
  );
}

class LibraryPlaylistPreview extends StatelessWidget {
  const LibraryPlaylistPreview({super.key, required this.playlists});

  final List<Playlist> playlists;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < 3; index++) ...[
          if (index > 0) const SizedBox(width: 12),
          Expanded(
            child: index >= playlists.length
                ? const SizedBox.shrink()
                : Builder(
                    builder: (context) {
                      final playlist = playlists[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => context.push(
                          '/playlist',
                          extra: PlaylistTarget.library(playlist),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final side = constraints.maxWidth.clamp(0.0, 170.0);
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: side,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SongArtwork(
                                      url: playlist.artworkUrl,
                                      cacheId: 'playlist:${playlist.localId}',
                                      size: side,
                                      radius: 9,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      playlist.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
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
  Widget build(BuildContext context) => ListTile(
    horizontalTitleGap: 14,
    minTileHeight: 54,
    minLeadingWidth: 26,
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
