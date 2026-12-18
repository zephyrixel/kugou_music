import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/cache/cache_policy.dart';
import 'package:kgmusic/core/models/pagination.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/core/widgets/paged_list_controller.dart';
import 'package:kgmusic/core/widgets/paged_list_footer.dart';

Future<Song?> pickPlaylistSong(BuildContext context, {required int userId}) =>
    showKgModalBottomSheet<Song>(
      context: context,
      task: true,
      builder: (_) => _PlaylistSongPicker(userId: userId),
    );

class _PlaylistSongPicker extends ConsumerStatefulWidget {
  const _PlaylistSongPicker({required this.userId});

  final int userId;

  @override
  ConsumerState<_PlaylistSongPicker> createState() =>
      _PlaylistSongPickerState();
}

class _PlaylistSongPickerState extends ConsumerState<_PlaylistSongPicker> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final PagedListController<Song> _results;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _results = PagedListController(
      itemId: (song) => song.id,
      fetchPage: (page, size, reload) => ref
          .read(musicRepositoryProvider)
          .search(
            _keyword,
            userId: widget.userId,
            page: page,
            pageSize: size,
            mode: reload ? CacheLoadMode.forceRefresh : CacheLoadMode.normal,
          )
          .map(
            (result) => PageSnapshot(
              items: result.songs,
              page: result.page,
              pageSize: result.pageSize,
              total: result.total,
            ),
          ),
    );
    _scroll.addListener(_loadMore);
  }

  void _loadMore() => _results.onScroll(_scroll.position);

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _results.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final keyword = text.trim();
    if (keyword.isEmpty) return;
    _keyword = keyword;
    _results.reset();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider.select((auth) => auth.snapshot.userId), (
      _,
      userId,
    ) {
      if (userId != widget.userId && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context);
      }
    });
    final colors = KgColors.of(context);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KgRadii.large),
      borderSide: BorderSide.none,
    );
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: constraints.maxWidth.clamp(0, 520).toDouble(),
        height: constraints.maxHeight.clamp(0, 520).toDouble(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 10, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '添加歌曲',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _input,
                onSubmitted: _submit,
                textInputAction: TextInputAction.search,
                contextMenuBuilder: kgTextSelectionToolbar,
                selectionControls: kgTextSelectionControls,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.surface,
                  hintText: '搜索歌曲或歌手',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: fieldBorder,
                  enabledBorder: fieldBorder,
                  focusedBorder: fieldBorder.copyWith(
                    borderSide: BorderSide(color: colors.accent),
                  ),
                  suffixIcon: IconButton(
                    onPressed: () => _submit(_input.text),
                    tooltip: '搜索歌曲',
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _results,
                builder: (context, child) {
                  if (_keyword.isEmpty) {
                    return const KgEmptyView('搜索并选择要添加的歌曲');
                  }
                  if (_results.initialError != null) {
                    return KgErrorView(
                      message: '歌曲搜索失败',
                      onRetry: _results.retry,
                      compact: true,
                    );
                  }
                  if (_results.initialLoading) {
                    return const KgLoadingView(compact: true);
                  }
                  if (_results.isEmpty) return const KgEmptyView('未找到歌曲');
                  final songs = _results.items;
                  final footers = pagedListFooters(_results);
                  return ListView.builder(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: songs.length + footers.length,
                    itemBuilder: (context, index) {
                      if (index >= songs.length) {
                        return footers[index - songs.length];
                      }
                      final song = songs[index];
                      return SongTile(
                        key: ValueKey(song.id),
                        song: song,
                        onTap: () => Navigator.pop(context, song),
                        trailing: const Icon(Icons.add_circle_outline_rounded),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
