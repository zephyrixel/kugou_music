import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_refresh.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/playlist_tile.dart';
import 'package:kgmusic/features/library/library_overview_sections.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key, this.playlistsOnly = false});

  final bool playlistsOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showDownloads = ref.watch(downloadManagerProvider) != null;
    final offlineCount = showDownloads
        ? ref.watch(
            downloadViewProvider.select(
              (data) => data.value?.jobs
                  .where((row) => row.status == DownloadState.ready)
                  .length,
            ),
          )
        : null;
    final playlists = ref.watch(libraryPlaylistsProvider);
    final historyCount = ref.watch(historyEntriesProvider).value?.length;
    final sync = ref.watch(librarySyncStatusProvider).value;
    final ready = ref.watch(libraryReadyProvider);
    final favorite = playlists.value
        ?.where((playlist) => playlist.isMyFavorite)
        .firstOrNull;
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.snapshot.userId),
    );
    final pins = ready && userId != null
        ? ref.watch(libraryPinsProvider(userId))
        : const AsyncData<List<String>>([]);
    final byId = {
      for (final playlist in playlists.value ?? const <Playlist>[])
        playlist.localId: playlist,
    };
    final pinned = [for (final id in pins.value ?? const <String>[]) ?byId[id]];
    final content = SafeArea(
      bottom: false,
      child: KgContentWidth(
        child: KgRefresh(
          onRefresh: () => syncLibrary(context, ref),
          child: CustomScrollView(
            key: PageStorageKey(
              playlistsOnly
                  ? 'library-playlists-scroll'
                  : 'library-overview-scroll',
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  KgSpacing.lg,
                  KgSpacing.xl,
                  KgSpacing.lg,
                  KgSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LibraryHeader(
                        canCreate: ready,
                        playlistsOnly: playlistsOnly,
                        onCreate: () => _createPlaylist(context, ref),
                        syncing: sync?.syncing ?? false,
                        onSync: () => syncLibrary(context, ref),
                      ),
                      if (!playlistsOnly) ...[
                        if (pinned.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const KgSectionHeader(title: '已置顶'),
                          const SizedBox(height: 10),
                          LibraryPinnedPlaylists(playlists: pinned),
                        ],
                        const SizedBox(height: 20),
                        LibraryCollectionLink(
                          icon: Icons.queue_music_rounded,
                          title: '歌单',
                          subtitle: null,
                          onTap: () => context.go('/library/playlists'),
                        ),
                        const Divider(height: 1, indent: 42),
                        LibraryCollectionLink(
                          icon: Icons.star_border_rounded,
                          title: '我喜欢',
                          subtitle: favorite == null
                              ? null
                              : '${favorite.availableTrackCount} 首歌曲',
                          onTap: () => context.go('/library/favorites'),
                        ),
                        const Divider(height: 1, indent: 42),
                        LibraryCollectionLink(
                          icon: Icons.history_rounded,
                          title: '最近播放',
                          subtitle: historyCount == null
                              ? null
                              : '$historyCount 条记录',
                          onTap: () => context.go('/library/history'),
                        ),
                        const Divider(height: 1, indent: 42),
                        if (showDownloads) ...[
                          LibraryCollectionLink(
                            icon: Icons.download_for_offline_outlined,
                            title: '已下载',
                            subtitle: offlineCount == null
                                ? null
                                : '$offlineCount 个离线文件',
                            onTap: () => context.go('/library/downloads'),
                          ),
                          const Divider(height: 1, indent: 42),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              if (playlistsOnly && !ready)
                SliverToBoxAdapter(
                  child: sync?.failed == true
                      ? KgErrorView(
                          message: '音乐库同步失败',
                          onRetry: () => syncLibrary(context, ref),
                        )
                      : const KgLoadingView(label: '正在同步音乐库'),
                )
              else if (playlistsOnly)
                _playlistSliver(context, ref, playlists, userId, pins),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: PlaybackInsets.scrollPadding(context, extra: 32),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Material(type: MaterialType.transparency, child: content);
  }

  Widget _playlistSliver(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Playlist>> playlists,
    int? userId,
    AsyncValue<List<String>> pins,
  ) => playlists.when(
    skipLoadingOnRefresh: true,
    loading: () => const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.all(KgSpacing.xl),
        child: KgLoadingView(label: '正在读取音乐库'),
      ),
    ),
    error: (error, _) => SliverToBoxAdapter(
      child: KgErrorView(
        message: '音乐库暂时无法加载，请稍后重试',
        onRetry: () async => ref.invalidate(libraryPlaylistsProvider),
      ),
    ),
    data: (items) {
      final visible = items
          .where((playlist) => !playlist.isMyFavorite)
          .toList(growable: false);
      if (visible.isEmpty) {
        return SliverToBoxAdapter(
          child: KgEmptyView(
            '还没有自建或收藏的歌单',
            icon: Icons.queue_music_rounded,
            action: KgGlassAction.icon(
              kind: KgGlassActionKind.primary,
              onPressed: () => _createPlaylist(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('创建歌单'),
            ),
          ),
        );
      }
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: KgSpacing.sm),
        sliver: SliverList.builder(
          itemCount: visible.length,
          itemBuilder: (context, index) {
            final playlist = visible[index];
            final localId = playlist.localId;
            final pinned = pins.value?.contains(localId) == true;
            return PlaylistTile(
              title: playlist.name,
              subtitle: _playlistSubtitle(playlist),
              artworkUrl: playlist.artworkUrl,
              cacheId: 'playlist:${playlist.localId}',
              badge: playlist.isCollected
                  ? '已收藏'
                  : playlist.isPrivate
                  ? '私密'
                  : null,
              trailing: userId == null || localId == null || !pins.hasValue
                  ? null
                  : KgGlassAction.icon(
                      tooltip: pinned
                          ? '取消置顶：${playlist.name}'
                          : '置顶：${playlist.name}',
                      isSelected: pinned,
                      icon: Icon(
                        pinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                      ),
                      onPressed: () async {
                        try {
                          await ref
                              .read(libraryRepositoryProvider)
                              .setPlaylistPinned(
                                userId,
                                localId,
                                pinned: !pinned,
                              );
                        } catch (_) {
                          if (context.mounted) {
                            showAppError(context, '无法更新置顶状态，请重试');
                          }
                        }
                      },
                    ),
              onTap: () => context.push(
                '/playlist',
                extra: PlaylistTarget.library(playlist),
              ),
            );
          },
        ),
      );
    },
  );

  String _playlistSubtitle(Playlist playlist) {
    final creator = playlist.creatorName?.trim();
    if (creator == null || creator.isEmpty) {
      return '${playlist.availableTrackCount} 首歌曲';
    }
    return '$creator · ${playlist.availableTrackCount} 首歌曲';
  }
}

Future<void> _createPlaylist(BuildContext context, WidgetRef ref) async {
  final result = await promptPlaylistName(
    context,
    title: '创建歌单',
    confirmLabel: '创建',
  );
  if (result == null || !context.mounted) return;
  try {
    await ref
        .read(libraryRepositoryProvider)
        .createPlaylist(result.name, private: result.private);
  } catch (_) {
    if (context.mounted) showAppError(context, '歌单创建失败，请稍后重试');
  }
}
