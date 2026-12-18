import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/playlists/playlist_song_picker.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/paged_list_footer.dart';
import 'package:kgmusic/features/playlists/playlist_scaffold.dart';
import 'package:kgmusic/features/playlists/library_playlist_pager.dart';

class LibraryPlaylistScreen extends ConsumerStatefulWidget {
  const LibraryPlaylistScreen({super.key, required this.playlist});

  final Playlist playlist;

  @override
  ConsumerState<LibraryPlaylistScreen> createState() =>
      _LibraryPlaylistScreenState();
}

class _LibraryPlaylistScreenState extends ConsumerState<LibraryPlaylistScreen> {
  final _scrollController = ScrollController();
  late final LibraryPlaylistPager _pager;
  bool _addingSong = false;

  @override
  void initState() {
    super.initState();
    _pager = LibraryPlaylistPager(
      repository: ref.read(libraryRepositoryProvider),
      localId: widget.playlist.localId!,
    );
    _pager.addListener(_onPagerChanged);
    _pager.attach();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _load({bool force = false}) =>
      force ? _pager.reset(forceRefresh: true) : _pager.retry();

  void _onPagerChanged() {
    if (mounted) setState(() {});
    _pager.loadAgainIfShort(_scrollController);
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      _pager.onScroll(_scrollController.position);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _pager.removeListener(_onPagerChanged);
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = ref.watch(libraryReadyProvider);
    final playlists = ref.watch(libraryPlaylistsProvider).value ?? const [];
    final current = playlists
        .where((item) => item.localId == widget.playlist.localId)
        .firstOrNull;
    final playlist = current ?? widget.playlist;
    final windowState = ref.watch(
      libraryPlaylistWindowProvider(widget.playlist.localId!),
    );
    final window = windowState.value ?? const LibraryPlaylistWindow.empty();
    final songs = window.songs;
    final count = playlist.availableTrackCount;
    final continuation = window.continuation(playlist, _pager.pageSize);
    final canAdd =
        canWrite &&
        current != null &&
        !playlist.isSystem &&
        playlist.isWritable &&
        playlist.listId != null &&
        playlist.tracksLoaded &&
        count == 0 &&
        songs.isEmpty &&
        !_pager.loading &&
        _pager.error == null;

    return Scaffold(
      body: PlaylistSongsView(
        title: playlist.name,
        subtitle: playlist.creatorName,
        description: playlist.intro,
        artwork: playlist.artworkUrl,
        cacheId: 'playlist:${playlist.localId}',
        count: count,
        appBarActions: [
          if (!playlist.isSystem)
            KgGlassMenuButton<String>(
              tooltip: '歌单操作',
              onSelected: (value) {
                if (value == 'edit' && !playlist.isCollected) {
                  unawaited(_edit(playlist));
                }
                if (value == 'delete') unawaited(_delete(playlist));
              },
              itemBuilder: (_) => [
                if (!playlist.isCollected)
                  const KgGlassMenuItem(
                    value: 'edit',
                    label: '编辑歌单',
                    icon: Icons.edit_outlined,
                  ),
                KgGlassMenuItem(
                  value: 'delete',
                  label: playlist.isCollected ? '取消收藏' : '删除歌单',
                  icon: Icons.remove_circle_outline_rounded,
                  destructive: true,
                ),
              ],
            ),
        ],
        songs: songs,
        downloadSongs: () => ref
            .read(libraryRepositoryProvider)
            .downloadSnapshot(playlist.localId!),
        // Only full-screen spinner when nothing to show yet.
        loading:
            (_pager.initialLoading || windowState.isLoading) && songs.isEmpty,
        error: _pager.initialError ?? windowState.error,
        onAddSong: canAdd ? () => _addSong(playlist) : null,
        scrollController: _scrollController,
        onRefresh: () => _load(force: true),
        onRetry: _load,
        onRemoveSong: playlist.isWritable
            ? (song) => ref
                  .read(libraryRepositoryProvider)
                  .removeSong(playlist.localId!, song)
            : null,
        // Reuse the same footer used by public playlists / search.
        footerSlivers: loadMoreFooterSlivers(
          loading: _pager.loadingMore,
          error: songs.isNotEmpty ? _pager.error : null,
          onRetry: () => _load(),
        ),
        queueRequest: (items) => ref
            .read(playbackQueueFactoryProvider)
            .libraryPlaylist(
              playlist: playlist,
              songs: items,
              count: count,
              nextPage: continuation.nextPage,
              hasMore: continuation.hasMore,
              pageSize: _pager.pageSize,
            ),
      ),
    );
  }

  Future<void> _addSong(Playlist playlist) async {
    if (_addingSong) return;
    final userId = ref.read(authControllerProvider).snapshot.userId;
    if (userId == null) return;
    final session = ref.read(accountSessionProvider);
    final generation = session.generation;
    setState(() => _addingSong = true);
    try {
      final Song? song = await pickPlaylistSong(context, userId: userId);
      if (song == null ||
          !mounted ||
          !session.isCurrent(generation) ||
          ref.read(authControllerProvider).snapshot.userId != userId ||
          !ref.read(libraryReadyProvider)) {
        return;
      }
      await ref
          .read(libraryRepositoryProvider)
          .addSong(playlist.localId!, song);
    } on PlaylistWriteUnconfirmed catch (error) {
      if (!mounted) return;
      showAppError(context, error.message);
      await _load(force: true);
    } catch (_) {
      if (mounted) showAppError(context, '未能添加歌曲，请稍后重试');
    } finally {
      if (mounted) setState(() => _addingSong = false);
    }
  }

  Future<void> _edit(Playlist playlist) async {
    final result = await promptPlaylistEdit(
      context,
      name: playlist.name,
      intro: playlist.intro ?? '',
      tags: playlist.tags ?? '',
      private: playlist.isPrivate,
    );
    if (result == null) return;
    try {
      await ref
          .read(libraryRepositoryProvider)
          .editPlaylist(
            playlist.localId!,
            name: result.name,
            intro: result.intro,
            tags: result.tags,
            private: result.private,
          );
    } catch (_) {
      if (mounted) showAppError(context, '歌单信息保存失败，请稍后重试');
    }
  }

  Future<void> _delete(Playlist playlist) async {
    final accepted = await confirmDialog(
      context,
      title: playlist.isCollected ? '取消收藏歌单？' : '删除歌单？',
      destructive: true,
      content: playlist.isCollected ? '取消收藏后，这个歌单将从音乐库中移除。' : '删除后将无法恢复，请谨慎操作。',
    );
    if (!accepted) return;
    try {
      await ref
          .read(libraryRepositoryProvider)
          .deletePlaylist(playlist.localId!);
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) showAppError(context, '歌单删除失败，请稍后重试');
    }
  }
}
