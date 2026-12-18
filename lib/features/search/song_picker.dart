import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/cache_policy.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/pagination.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:kgmusic/core/widgets/paged_list_controller.dart';
import 'package:kgmusic/core/widgets/paged_list_footer.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';

/// Choose one real catalog song. A destination can reject the selection with
/// inline feedback without duplicating search, pagination or keyboard state.
Future<Song?> pickSong(
  BuildContext context, {
  required int? userId,
  required String title,
  Future<String?> Function(Song)? onSelect,
}) => showKgModalBottomSheet<Song>(
  context: context,
  task: true,
  builder: (context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.72,
    child: _SongPicker(userId: userId, title: title, onSelect: onSelect),
  ),
);

class _SongPicker extends ConsumerStatefulWidget {
  const _SongPicker({required this.userId, required this.title, this.onSelect});

  final int? userId;
  final String title;
  final Future<String?> Function(Song)? onSelect;

  @override
  ConsumerState<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends ConsumerState<_SongPicker> {
  final _editor = TextEditingController();
  late final _pager = PagedListController<Song>(
    itemId: (song) => song.id,
    fetchPage: (page, pageSize, refresh) => ref
        .read(musicRepositoryProvider)
        .search(
          _keyword,
          userId: widget.userId,
          page: page,
          pageSize: pageSize,
          mode: refresh ? CacheLoadMode.forceRefresh : CacheLoadMode.normal,
        )
        .map(
          (page) => PageSnapshot(
            items: page.songs,
            page: page.page,
            pageSize: page.pageSize,
            total: page.total,
          ),
        ),
  );
  String _keyword = '';
  bool _saving = false;
  String? _message;

  @override
  void dispose() {
    _pager.dispose();
    _editor.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final keyword = text.trim();
    setState(() {
      _message = null;
      _keyword = keyword;
    });
    if (keyword.isEmpty) {
      _pager.clear();
    } else {
      FocusScope.of(context).unfocus();
      _pager.reset();
    }
  }

  Future<void> _add(Song song) async {
    if (_saving ||
        ref.read(authControllerProvider).snapshot.userId != widget.userId) {
      return;
    }
    final select = widget.onSelect;
    if (select == null) {
      Navigator.of(context).pop(song);
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    final message = await select(song);
    if (!mounted) return;
    if (message == null) {
      if (ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop(song);
      }
      return;
    }
    setState(() {
      _saving = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final account = ref.watch(
      authControllerProvider.select((state) => state.snapshot.userId),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 170;
        final editorFits = constraints.maxHeight >= 64;
        return Padding(
          padding: EdgeInsets.all(compact ? 4 : 12),
          child: Column(
            children: [
              if (!compact || account != widget.userId || !editorFits)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: '关闭添加歌曲',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              if (account == widget.userId && editorFits) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _editor,
                    contextMenuBuilder: kgTextSelectionToolbar,
                    selectionControls: kgTextSelectionControls,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submit,
                    decoration: InputDecoration(
                      hintText: '搜索歌曲',
                      filled: true,
                      fillColor: colors.surface,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(KgRadii.pill),
                        ),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: compact
                          ? IconButton(
                              tooltip: '关闭添加歌曲',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded),
                            )
                          : IconButton(
                              tooltip: '搜索歌曲',
                              onPressed: () => _submit(_editor.text),
                              icon: const Icon(Icons.search_rounded),
                            ),
                    ),
                  ),
                ),
                if (_message case final message? when !compact)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Semantics(liveRegion: true, child: Text(message)),
                  ),
                Expanded(
                  child: ListenableBuilder(
                    listenable: _pager,
                    builder: (context, _) => _buildResults(),
                  ),
                ),
              ] else if (!compact)
                const Expanded(child: KgEmptyView('账号已切换，请重新打开')),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResults() {
    if (_keyword.isEmpty) return const KgEmptyView('输入歌曲或歌手名称');
    if (_pager.initialLoading) return const KgLoadingView(label: '正在搜索');
    if (_pager.initialError != null) {
      return KgErrorView(
        message: '歌曲搜索失败',
        onRetry: _pager.retry,
        compact: true,
      );
    }
    final songs = _pager.items;
    if (songs.isEmpty) return const KgEmptyView('未找到相关歌曲');
    final footers = pagedListFooters(_pager);
    return ListView.builder(
      key: ValueKey(_keyword),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount:
          songs.length +
          footers.length +
          (_pager.hasMore && footers.isEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < songs.length) {
          final song = songs[index];
          return SongTile(
            song: song,
            onTap: () => _add(song),
            trailing: const Icon(Icons.add_rounded),
          );
        }
        return footers.isNotEmpty
            ? footers[index - songs.length]
            : TextButton(onPressed: _pager.loadMore, child: const Text('更多歌曲'));
      },
    );
  }
}
