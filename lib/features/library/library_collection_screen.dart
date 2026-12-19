import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/widgets/kg_back_button.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/kg_refresh.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/features/library/library_overview_sections.dart'
    show syncLibrary;
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/paged_list_footer.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/core/widgets/playback_song_tile.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';
import 'package:kgmusic/features/playlists/library_playlist_pager.dart';

enum LibraryCollectionKind { favorites, history }

class LibraryCollectionScreen extends ConsumerWidget {
  const LibraryCollectionScreen({super.key, required this.kind});

  final LibraryCollectionKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: glass.GlassAppBar(
      toolbarHeight: kToolbarHeight,
      leading: KgBackButton.forRoute(context),
      title: Text(kind == LibraryCollectionKind.favorites ? '我喜欢' : '最近播放'),
    ),
    body: kind == LibraryCollectionKind.favorites
        ? const _FavoriteSongs()
        : const _HistorySongs(),
  );
}

class _FavoriteSongs extends ConsumerWidget {
  const _FavoriteSongs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.snapshot.userId),
    );
    return ref
        .watch(libraryPlaylistsProvider)
        .when(
          loading: () => const KgLoadingView(label: '正在读取收藏'),
          error: (_, _) => KgErrorView(
            message: '收藏歌单暂时无法加载',
            onRetry: () async => ref.invalidate(libraryPlaylistsProvider),
          ),
          data: (playlists) {
            final favorite = playlists
                .where((list) => list.isMyFavorite)
                .firstOrNull;
            if (favorite == null || favorite.localId == null) {
              return KgEmptyView(
                '还没有收藏歌曲',
                action: KgGlassAction(
                  onPressed: () => syncLibrary(context, ref),
                  child: const Text('同步音乐库'),
                ),
              );
            }
            return _FavoritePlaylist(
              key: PageStorageKey((userId, favorite.localId)),
              playlist: favorite,
            );
          },
        );
  }
}

class _FavoritePlaylist extends ConsumerStatefulWidget {
  const _FavoritePlaylist({super.key, required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<_FavoritePlaylist> createState() => _FavoritePlaylistState();
}

class _FavoritePlaylistState extends ConsumerState<_FavoritePlaylist> {
  final _scrollController = ScrollController();
  late final LibraryPlaylistPager _pager;

  @override
  void initState() {
    super.initState();
    _pager = LibraryPlaylistPager(
      repository: ref.read(libraryRepositoryProvider),
      localId: widget.playlist.localId!,
    )..attach();
    _pager.addListener(_onPagerChanged);
    _scrollController.addListener(_onScroll);
  }

  Future<void> _refresh() => _pager.reset(forceRefresh: true);

  void _onScroll() {
    if (_scrollController.hasClients) {
      _pager.onScroll(_scrollController.position);
    }
  }

  void _onPagerChanged() {
    if (!mounted) return;
    setState(() {});
    _pager.loadAgainIfShort(_scrollController);
  }

  @override
  void dispose() {
    _pager.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlist = widget.playlist;
    return ref
        .watch(libraryPlaylistWindowProvider(playlist.localId!))
        .when(
          loading: () => const KgLoadingView(label: '正在读取收藏'),
          error: (_, _) => KgErrorView(
            message: '收藏歌曲暂时无法加载，请稍后重试',
            onRetry: () async {
              ref.invalidate(libraryPlaylistWindowProvider(playlist.localId!));
              await _refresh();
            },
          ),
          data: (window) {
            final songs = window.songs;
            final continuation = window.continuation(playlist, _pager.pageSize);
            return _SongCollectionView(
              songs: songs,
              emptyMessage: '还没有收藏歌曲',
              label: '${songs.length} 首收藏',
              queueTitle: '我喜欢',
              queueKind: PlaybackQueueOriginKind.favorites,
              scrollController: _scrollController,
              pager: _pager,
              onRefresh: _refresh,
              queueRequest: (items) => ref
                  .read(playbackQueueFactoryProvider)
                  .libraryPlaylist(
                    playlist: playlist,
                    songs: items,
                    count: playlist.availableTrackCount,
                    nextPage: continuation.nextPage,
                    hasMore: continuation.hasMore,
                  ),
              trailingBuilder: (song) => KgGlassAction.icon(
                tooltip: '取消喜欢',
                onPressed: () =>
                    toggleSongFavorite(context, ref, song, liked: false),
                icon: const Icon(Icons.favorite_rounded, size: 20),
              ),
            );
          },
        );
  }
}

class _HistorySongs extends ConsumerWidget {
  const _HistorySongs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(historyEntriesProvider);
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () => const KgLoadingView(label: '正在读取播放记录'),
      error: (error, _) => KgErrorView(
        message: '播放记录暂时无法加载，请稍后重试',
        onRetry: () async => ref.invalidate(historyEntriesProvider),
      ),
      data: (entries) => _SongCollectionView(
        songs: entries.map((entry) => entry.song).toList(growable: false),
        emptyMessage: '播放记录会出现在这里',
        label: '最近 ${entries.length} 首',
        queueTitle: '最近播放',
        queueKind: PlaybackQueueOriginKind.history,
      ),
    );
  }
}

class _SongCollectionView extends ConsumerWidget {
  const _SongCollectionView({
    required this.songs,
    required this.emptyMessage,
    required this.label,
    required this.queueTitle,
    required this.queueKind,
    this.trailingBuilder,
    this.queueRequest,
    this.scrollController,
    this.pager,
    this.onRefresh,
  });

  final List<Song> songs;
  final String emptyMessage;
  final String label;
  final String queueTitle;
  final PlaybackQueueOriginKind queueKind;
  final Widget Function(Song song)? trailingBuilder;
  final PlaybackQueueRequest Function(List<Song> songs)? queueRequest;
  final ScrollController? scrollController;
  final LibraryPlaylistPager? pager;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty && (pager?.initialLoading ?? false)) {
      return const KgLoadingView(label: '正在加载歌曲');
    }
    if (songs.isEmpty && pager?.error != null) {
      return KgErrorView(message: '收藏加载失败，请重试', onRetry: pager!.retry);
    }
    if (songs.isEmpty) {
      return KgEmptyView(
        emptyMessage,
        action: onRefresh == null
            ? null
            : KgGlassAction(onPressed: onRefresh, child: const Text('刷新收藏')),
      );
    }
    final footers = pager == null
        ? const <Widget>[]
        : loadMoreFooters(
            loading: pager!.loadingMore,
            error: pager!.error,
            onRetry: pager!.retry,
          );
    final list = ListView.builder(
      key: PageStorageKey(queueKind),
      controller: scrollController,
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        top: KgSpacing.xs,
        bottom: PlaybackInsets.scrollPadding(context),
      ),
      itemCount: songs.length + 1 + footers.length,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              KgSpacing.lg,
              KgSpacing.xs,
              KgSpacing.lg,
              KgSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(child: Text(label)),
                KgGlassAction.icon(
                  kind: KgGlassActionKind.secondary,
                  onPressed: () => playSong(
                    context,
                    ref,
                    songs.first,
                    queueRequest:
                        queueRequest?.call(songs) ??
                        PlaybackQueueRequest.snapshot(
                          title: queueTitle,
                          songs: songs,
                          kind: queueKind,
                        ),
                  ),
                  foregroundColor: KgColors.of(context).background,
                  backgroundColor: KgColors.of(context).textPrimary,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('播放全部'),
                ),
              ],
            ),
          );
        }
        if (index > songs.length) return footers[index - songs.length - 1];
        final song = songs[index - 1];
        return PlaybackSongTile(
          key: ValueKey(song.id),
          song: song,
          variant: SongTileVariant.artwork,
          onTap: () => playSong(
            context,
            ref,
            song,
            queueRequest:
                queueRequest?.call(songs) ??
                PlaybackQueueRequest.snapshot(
                  title: queueTitle,
                  songs: songs,
                  kind: queueKind,
                ),
          ),
          trailing: trailingBuilder?.call(song),
        );
      },
    );
    final refresh = onRefresh;
    return refresh == null ? list : KgRefresh(onRefresh: refresh, child: list);
  }
}
