import 'dart:math';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:kgmusic/core/widgets/kg_back_button.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/kg_refresh.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/core/widgets/playback_song_tile.dart';
import 'package:kgmusic/core/widgets/song_tile_actions.dart';
import 'package:kgmusic/features/playlists/playlist_header.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/features/downloads/download_prompt.dart';

/// Shared playlist detail body: header + play-all row + loading/error/empty/list.
class PlaylistSongsView extends ConsumerStatefulWidget {
  const PlaylistSongsView({
    super.key,
    required this.title,
    required this.artwork,
    required this.cacheId,
    required this.count,
    required this.songs,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onRetry,
    this.subtitle,
    this.description,
    this.scrollController,
    this.appBarActions = const [],
    this.actions,
    this.trailing,
    this.footerSlivers = const [],
    this.onRemoveSong,
    this.onAddSong,
    this.queueRequest,
    this.downloadSongs,
  });

  final String title;
  final String? artwork;
  final String cacheId;
  final int count;
  final String? subtitle;
  final String? description;
  final List<Song> songs;
  final bool loading;
  final Object? error;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onRetry;
  final ScrollController? scrollController;
  final List<Widget> appBarActions;

  /// Extra controls after the play-all button (e.g. collect).
  final List<Widget>? actions;

  /// Optional trailing widgets in the play-all row (right side).
  final Widget? trailing;

  /// Extra slivers after the song list (load-more indicator, etc.).
  final List<Widget> footerSlivers;

  /// Optional removal action for an editable playlist.
  final Future<void> Function(Song song)? onRemoveSong;
  final VoidCallback? onAddSong;

  final PlaybackQueueRequest Function(List<Song> songs)? queueRequest;
  final Future<List<Song>> Function()? downloadSongs;

  @override
  ConsumerState<PlaylistSongsView> createState() => _PlaylistSongsViewState();
}

class _PlaylistSongsViewState extends ConsumerState<PlaylistSongsView> {
  final _titlePaintKey = GlobalKey();
  final _headingEnd = ValueNotifier<double?>(null);
  bool _measurementPending = false;

  void _measureTitleAfterLayout() {
    if (_measurementPending) return;
    _measurementPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementPending = false;
      if (!mounted) return;
      final title = _titlePaintKey.currentContext?.findRenderObject();
      if (title is! RenderBox || !title.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(title);
      if (viewport == null) return;
      // Flutter's reveal offset already accounts for the pinned toolbar. Add
      // the real text height to find the offset where its last line clears it.
      final headingEnd =
          viewport.getOffsetToReveal(title, 0).offset + title.size.height;
      if (headingEnd.isFinite &&
          (_headingEnd.value == null ||
              (headingEnd - _headingEnd.value!).abs() > 0.5)) {
        _headingEnd.value = headingEnd;
      }
    });
  }

  @override
  void dispose() {
    _headingEnd.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PlaylistSongsView(
      :title,
      :artwork,
      :cacheId,
      :count,
      :subtitle,
      :description,
      :songs,
      :loading,
      :error,
      :onRefresh,
      :onRetry,
      :scrollController,
      :appBarActions,
      :actions,
      :trailing,
      :footerSlivers,
      :onRemoveSong,
      :onAddSong,
      :queueRequest,
      :downloadSongs,
    ) = widget;
    final hasControls =
        songs.isNotEmpty || actions?.isNotEmpty == true || trailing != null;
    final downloadsEnabled = ref.watch(downloadManagerProvider) != null;
    PlaybackQueueRequest request() =>
        queueRequest?.call(songs) ??
        PlaybackQueueRequest.snapshot(title: title, songs: songs);
    return KgContentWidth(
      child: KgRefresh(
        onRefresh: onRefresh,
        child: CustomScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverLayoutBuilder(
              builder: (context, constraints) {
                _measureTitleAfterLayout();
                final offset = constraints.scrollOffset;
                return PinnedHeaderSliver(
                  child: ValueListenableBuilder<double?>(
                    valueListenable: _headingEnd,
                    builder: (context, end, _) {
                      final compact = end == null
                          ? 0.0
                          : ((offset - end - KgSpacing.xs) / KgSpacing.sm)
                                .clamp(0.0, 1.0);
                      // Once the controls join, the only fade is below both
                      // pinned pieces. While the cover leads, the toolbar
                      // still has its normal soft edge.
                      return KgScrollEdge(
                        progress: (offset / KgSpacing.xl).clamp(0, 1),
                        joinBelow: hasControls ? compact : 0,
                        child: glass.GlassAppBar(
                          toolbarHeight: kToolbarHeight,
                          surfaceStyle:
                              glass.GlassAppBarSurfaceStyle.transparent,
                          leading: KgBackButton.forRoute(context),
                          actions: [
                            if (downloadSongs case final load?
                                when downloadsEnabled)
                              KgGlassMenuButton<_PlaylistDownload>(
                                tooltip: '歌单下载',
                                icon: const Icon(Icons.download_rounded),
                                itemBuilder: (_) => const [
                                  KgGlassMenuItem(
                                    value: _PlaylistDownload.all,
                                    label: '下载整张歌单',
                                    icon: Icons.download_rounded,
                                  ),
                                  KgGlassMenuItem(
                                    value: _PlaylistDownload.select,
                                    label: '选择歌曲下载',
                                    icon: Icons.checklist_rounded,
                                  ),
                                  KgGlassMenuItem(
                                    value: _PlaylistDownload.quality,
                                    label: '整张歌单下载为…',
                                    icon: Icons.graphic_eq_rounded,
                                  ),
                                ],
                                onSelected: (action) async {
                                  if (action == _PlaylistDownload.all) {
                                    await downloadAtPreferredQuality(
                                      context,
                                      ref,
                                      title: title,
                                      songs: load,
                                      showPreparation: true,
                                    );
                                    return;
                                  }
                                  await showDownloadPrompt(
                                    context,
                                    ref,
                                    title: title,
                                    songs: load,
                                    selectTracks:
                                        action == _PlaylistDownload.select,
                                  );
                                },
                              ),
                            ...appBarActions,
                          ],
                          title: Semantics(
                            header: true,
                            label: title,
                            excludeSemantics: true,
                            child: Opacity(
                              opacity: MediaQuery.disableAnimationsOf(context)
                                  ? (compact >= 0.5 ? 1.0 : 0.0)
                                  : compact,
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: PlaylistHeader(
                title: title,
                titlePaintKey: _titlePaintKey,
                subtitle: subtitle,
                description: description,
                artwork: artwork,
                cacheId: cacheId,
                count: count,
              ),
            ),
            if (hasControls)
              PinnedHeaderSliver(
                child: _PlaylistControls(
                  actions: actions,
                  trailing: trailing,
                  onPlay: songs.isEmpty
                      ? null
                      : () => playSong(
                          context,
                          ref,
                          songs.first,
                          queueRequest: request(),
                          startOrder: PlaybackOrder.sequential,
                        ),
                  onShuffle: songs.isEmpty
                      ? null
                      : () => playSong(
                          context,
                          ref,
                          songs[Random().nextInt(songs.length)],
                          queueRequest: request(),
                          startOrder: PlaybackOrder.shuffle,
                        ),
                ),
              ),
            if (loading && songs.isEmpty)
              const SliverToBoxAdapter(child: KgSongListSkeleton())
            else if (error != null && songs.isEmpty)
              SliverToBoxAdapter(
                child: KgErrorView(message: '歌单加载失败', onRetry: onRetry),
              )
            else if (songs.isEmpty)
              SliverToBoxAdapter(
                child: KgEmptyView(
                  '歌单中没有歌曲',
                  action: onAddSong == null
                      ? null
                      : _PlaylistAction(
                          onPressed: onAddSong,
                          icon: Icons.add_rounded,
                          label: '添加歌曲',
                          emphasized: true,
                        ),
                ),
              )
            else
              DecoratedSliver(
                decoration: BoxDecoration(
                  color: KgColors.of(context).background,
                ),
                sliver: SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final song = songs[index];
                    return SongTileActions(
                      song: song,
                      onRemove: onRemoveSong == null
                          ? null
                          : () => onRemoveSong(song),
                      builder: (more) => PlaybackSongTile(
                        song: song,
                        variant: SongTileVariant.artwork,
                        onTap: () => playSong(
                          context,
                          ref,
                          song,
                          queueRequest: request(),
                        ),
                        trailing: more,
                      ),
                    );
                  },
                ),
              ),
            ...footerSlivers,
            SliverToBoxAdapter(
              child: SizedBox(height: PlaybackInsets.scrollPadding(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistControls extends StatelessWidget {
  const _PlaylistControls({
    required this.onPlay,
    required this.onShuffle,
    required this.actions,
    required this.trailing,
  });

  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final List<Widget>? actions;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final background = KgColors.of(context).background;
    return Column(
      key: const ValueKey('playlist-playback-controls'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: background,
          child: Padding(
            // The decorative edge uses the original bottom padding, so
            // pinning and the two action hit boxes retain their geometry.
            padding: const EdgeInsets.only(left: 20, top: 8, right: 20),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onPlay != null) ...[
                  _PlaylistAction(
                    onPressed: onPlay,
                    icon: Icons.play_arrow_rounded,
                    label: '播放全部',
                    emphasized: true,
                  ),
                  _PlaylistAction(
                    onPressed: onShuffle,
                    icon: Icons.shuffle_rounded,
                    label: '随机播放',
                  ),
                ],
                ...?actions,
                ?trailing,
              ],
            ),
          ),
        ),
        IgnorePointer(
          child: SizedBox(
            height: KgSpacing.sm,
            child: DecoratedBox(
              key: const ValueKey('playlist-scroll-boundary'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    background,
                    KgGlassSettings.solidOf(context)
                        ? background
                        : background.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlaylistAction extends StatelessWidget {
  const _PlaylistAction({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.emphasized = false,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => KgGlassAction.icon(
    kind: KgGlassActionKind.secondary,
    onPressed: onPressed,
    foregroundColor: emphasized
        ? KgColors.of(context).background
        : KgColors.of(context).textPrimary,
    backgroundColor: emphasized
        ? KgColors.of(context).textPrimary
        : KgColors.of(context).surface,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    icon: Icon(icon, size: 20),
    label: Text(label, textAlign: TextAlign.center),
  );
}

enum _PlaylistDownload { all, select, quality }
