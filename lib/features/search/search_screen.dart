import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/cache_policy.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/pagination.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_choice_tabs.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:kgmusic/core/widgets/paged_list_controller.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';
import 'package:kgmusic/features/search/search_input_handoff.dart';
import 'package:kgmusic/features/search/search_results.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode(debugLabel: 'music-search');
  final _recent = <String>[];
  final _songScrollController = ScrollController();
  final _playlistScrollController = ScrollController();
  ScrollController get _scrollController => _kind == SearchKind.songs
      ? _songScrollController
      : _playlistScrollController;
  Timer? _debounce;
  SearchKind _kind = SearchKind.songs;
  String _keyword = '';
  PageStorageBucket _resultsStorage = PageStorageBucket();
  bool _searchKeyboardSession = false;

  late final PagedListController<Song> _songPager;
  late final PagedListController<PlaylistSearchHit> _playlistPager;

  PagedListController get _activePager =>
      _kind == SearchKind.songs ? _songPager : _playlistPager;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onEditorFocusChanged);
    _songPager = PagedListController<Song>(
      pageSize: 30,
      itemId: (song) => song.id,
      fetchPage: (page, pageSize, forceRefresh) {
        final keyword = _keyword;
        final userId = ref.read(authControllerProvider).snapshot.userId;
        return ref
            .read(musicRepositoryProvider)
            .search(
              keyword,
              userId: userId,
              page: page,
              pageSize: pageSize,
              mode: forceRefresh
                  ? CacheLoadMode.forceRefresh
                  : CacheLoadMode.normal,
            )
            .map(
              (result) => PageSnapshot(
                items: result.songs,
                page: result.page,
                pageSize: result.pageSize,
                total: result.total,
              ),
            );
      },
    );
    _playlistPager = PagedListController<PlaylistSearchHit>(
      pageSize: 30,
      itemId: (hit) =>
          hit.globalCollectionId ??
          hit.specialId?.toString() ??
          '${hit.name}:${hit.creatorUserId}',
      fetchPage: (page, pageSize, forceRefresh) {
        final keyword = _keyword;
        final userId = ref.read(authControllerProvider).snapshot.userId;
        return ref
            .read(musicRepositoryProvider)
            .searchPlaylists(
              keyword,
              userId: userId,
              page: page,
              pageSize: pageSize,
              mode: forceRefresh
                  ? CacheLoadMode.forceRefresh
                  : CacheLoadMode.normal,
            )
            .map(
              (result) => PageSnapshot(
                items: result.items,
                page: result.page,
                pageSize: result.pageSize,
                total: result.total,
              ),
            );
      },
    );
    _songPager.addListener(_onSongPage);
    _playlistPager.addListener(_onPlaylistPage);
    _songScrollController.addListener(_onScroll);
    _playlistScrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _songPager.removeListener(_onSongPage);
    _playlistPager.removeListener(_onPlaylistPage);
    _songPager.dispose();
    _playlistPager.dispose();
    _songScrollController.dispose();
    _playlistScrollController.dispose();
    _controller.dispose();
    _focusNode.removeListener(_onEditorFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onEditorFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onSongPage() => _onPagerChanged(SearchKind.songs);
  void _onPlaylistPage() => _onPagerChanged(SearchKind.playlists);

  void _onPagerChanged(SearchKind kind) {
    if (!mounted || _kind != kind) return;
    setState(() {});
    _activePager.loadAgainIfShort(_scrollController);
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      _activePager.onScroll(_scrollController.position);
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _clearSearch();
      return;
    }
    setState(() {});
    final composing = _controller.value.composing;
    if (composing.isValid && !composing.isCollapsed) return;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_runSearch(trimmed)),
    );
  }

  Future<void> _runSearch(String keyword) async {
    _debounce?.cancel();
    if (!mounted) return;
    final normalized = keyword.trim();
    if (normalized.isEmpty) {
      _clearSearch();
      return;
    }
    final keywordChanged = normalized != _keyword;
    if (keywordChanged) {
      _songPager.clear();
      _playlistPager.clear();
    }
    setState(() {
      _keyword = normalized;
      if (keywordChanged) _resultsStorage = PageStorageBucket();
    });
    if (keywordChanged && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    await _activePager.reset();
  }

  Future<void> _submit(String input) async {
    final query = input.trim();
    if (query.isNotEmpty) {
      _recent.remove(query);
      _recent.insert(0, query);
      if (_recent.length > 8) _recent.removeLast();
    }
    await _runSearch(query);
  }

  void _selectKind(SearchKind next) {
    setState(() => _kind = next);
    if (_keyword.isNotEmpty) _activePager.attach();
  }

  void _chooseCategory(SearchKind next) {
    _selectKind(next);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: KgContentWidth(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
          final compact =
              constraints.maxHeight < 400 ||
              (largeText &&
                  constraints.maxHeight < KgBreakpoints.compactHeight);
          final colors = KgColors.of(context);
          final mobileHandoff = PlaybackInsets.mobileSearchHandoffOf(context);
          final typeface = kgTextFieldTypeface(context);
          final search = glass.GlassTextField(
            selectionControls: kgTextSelectionControls,
            textStyle: typeface,
            placeholderStyle: typeface,
            controller: _controller,
            focusNode: _focusNode,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: _submit,
            // Mobile scope taps must not dismiss the existing IME session.
            // The library's default outside policy unfocuses for touch too.
            onTapOutside: mobileHandoff
                ? (event) {
                    if (event.kind != PointerDeviceKind.touch) {
                      _focusNode.unfocus();
                    }
                  }
                : null,
            minHeight: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            shape: const glass.LiquidRoundedRectangle(
              borderRadius: KgRadii.pill,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 21,
              color: colors.textMuted,
            ),
            placeholder: _kind == SearchKind.songs ? '歌曲、歌手或专辑' : '搜索公开歌单',
            suffixIcon: KgStateTransition(
              alignment: Alignment.center,
              child: _controller.text.isEmpty
                  ? const SizedBox(width: 44)
                  : TextFieldTapRegion(
                      child: KgGlassAction.icon(
                        onPressed: _clearSearch,
                        tooltip: '清空搜索',
                        foregroundColor: colors.textMuted,
                        iconSize: 20,
                        icon: const Icon(CupertinoIcons.clear_circled_solid),
                      ),
                    ),
            ),
          );
          final showModes =
              _focusNode.hasFocus ||
              _controller.text.isNotEmpty ||
              _searchKeyboardSession ||
              // In a very shallow viewport the browse tiles may be below
              // the fold; keep the actual scope selector accessible instead.
              constraints.maxHeight < 180;
          final tabs = KgChoiceTabs<SearchKind>(
            options: const {SearchKind.songs: '歌曲', SearchKind.playlists: '歌单'},
            value: _kind,
            pill: true,
            onChanged: _selectKind,
          );
          final loading = _keyword.isNotEmpty && _activePager.initialLoading;
          final results = PageStorage(
            bucket: _resultsStorage,
            child: KgStateTransition(
              retainOutgoing: false,
              duration: KgMotion.resolve(context, KgMotion.medium),
              child: _keyword.isEmpty
                  ? _SearchSuggestions(
                      recent: _recent,
                      onChoose: (query) {
                        _controller.value = TextEditingValue(
                          text: query,
                          selection: TextSelection.collapsed(
                            offset: query.length,
                          ),
                        );
                        _focusNode.unfocus();
                        unawaited(_submit(query));
                      },
                      onClear: () => setState(_recent.clear),
                      onCategory: _chooseCategory,
                    )
                  : SearchResults(
                      key: ValueKey(_bodyKey),
                      kind: _kind,
                      keyword: _keyword,
                      songPager: _songPager,
                      playlistPager: _playlistPager,
                      scrollController: _scrollController,
                    ),
            ),
          );
          if (mobileHandoff) {
            final inset = PlaybackInsets.keyboardInsetOf(context);
            if (inset <= 0) {
              _searchKeyboardSession = false;
            } else if (_focusNode.hasFocus) {
              _searchKeyboardSession = true;
            }
            final progress = _searchKeyboardSession
                ? PlaybackInsets.searchKeyboardProgress(context, inset)
                : 0.0;
            final songs = _kind == SearchKind.songs;
            return PopScope(
              canPop: !_focusNode.hasFocus,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop && _focusNode.hasFocus) _focusNode.unfocus();
              },
              child: SearchInputHandoff(
                progress: progress,
                compact:
                    MediaQuery.sizeOf(context).height <
                    (largeText ? KgBreakpoints.compactHeight : 400),
                title: const _SearchTitle(),
                showTabs: showModes,
                editor: search,
                tabs: tabs,
                compactTabs: KgGlassAction.icon(
                  minimumSize: const Size(48, 48),
                  tooltip: songs ? '歌曲搜索，切换到歌单搜索' : '歌单搜索，切换到歌曲搜索',
                  onPressed: () => _selectKind(
                    songs ? SearchKind.playlists : SearchKind.songs,
                  ),
                  icon: Icon(
                    songs
                        ? CupertinoIcons.music_note
                        : CupertinoIcons.music_note_list,
                  ),
                ),
                progressBar: loading
                    ? const KgLinearProgress(minHeight: 2, label: '正在搜索')
                    : const SizedBox.shrink(),
                results: results,
              ),
            );
          }
          final header = _SearchHeader(
            search: search,
            tabs: showModes ? tabs : null,
            compact: compact,
            horizontal:
                compact && constraints.maxWidth >= KgBreakpoints.mediumWidth,
            loading: loading,
          );
          final height = constraints.maxHeight;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (height < 180)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: height * 0.68),
                  child: SingleChildScrollView(child: header),
                )
              else
                header,
              Expanded(child: results),
            ],
          );
        },
      ),
    ),
  );

  String get _bodyKey {
    if (_keyword.isEmpty) return 'empty';
    if (_activePager.initialLoading && _activePager.items.isEmpty) {
      return 'loading-$_kind';
    }
    if (_activePager.initialError != null && _activePager.items.isEmpty) {
      return 'error-$_kind';
    }
    return 'results-$_kind';
  }

  void _clearSearch() {
    _debounce?.cancel();
    _controller.clear();
    _songPager.clear();
    _playlistPager.clear();
    setState(() {
      _keyword = '';
      _resultsStorage = PageStorageBucket();
    });
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.search,
    required this.tabs,
    required this.compact,
    required this.horizontal,
    required this.loading,
  });

  final Widget search;
  final Widget? tabs;
  final bool compact;
  final bool horizontal;
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      KgSpacing.lg,
      compact ? KgSpacing.sm : KgSpacing.xl,
      KgSpacing.lg,
      KgSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact) ...[
          const _SearchTitle(),
          const SizedBox(height: KgSpacing.lg),
        ],
        if (horizontal && tabs != null)
          Row(
            children: [
              Expanded(child: search),
              const SizedBox(width: KgSpacing.lg),
              tabs!,
            ],
          )
        else ...[
          search,
          if (tabs case final modes?) ...[
            const SizedBox(height: KgSpacing.xs),
            modes,
          ],
        ],
        const SizedBox(height: KgSpacing.xs),
        SizedBox(
          height: 2,
          child: loading
              ? const KgLinearProgress(minHeight: 2, label: '正在搜索')
              : null,
        ),
      ],
    ),
  );
}

class _SearchTitle extends StatelessWidget {
  const _SearchTitle();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text('搜索', style: Theme.of(context).textTheme.headlineLarge),
        ),
      ),
      const AccountAvatarButton(),
    ],
  );
}

/// Real KG search modes only; no genre or lyric search if the SDK cannot
/// supply it. Recent terms are kept in memory for this search branch.
class _SearchSuggestions extends StatelessWidget {
  const _SearchSuggestions({
    required this.recent,
    required this.onChoose,
    required this.onClear,
    required this.onCategory,
  });

  final List<String> recent;
  final ValueChanged<String> onChoose;
  final VoidCallback onClear;
  final ValueChanged<SearchKind> onCategory;

  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('search-suggestions'),
    padding: EdgeInsets.fromLTRB(
      20,
      14,
      20,
      PlaybackInsets.scrollPadding(context),
    ),
    children: [
      if (recent.isNotEmpty) ...[
        KgSectionHeader(
          title: '最近搜索',
          action: KgGlassAction(onPressed: onClear, child: const Text('清除')),
        ),
        for (final query in recent)
          glass.GlassListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            leading: const Icon(Icons.history_rounded),
            title: Text(query, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.north_west_rounded, size: 17),
            onTap: () => onChoose(query),
          ),
        const SizedBox(height: 18),
      ],
      const KgSectionHeader(title: '浏览'),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _SearchCategory(
              title: '找歌曲',
              icon: Icons.music_note_rounded,
              color: const Color(0xFF24488C),
              onTap: () => onCategory(SearchKind.songs),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SearchCategory(
              title: '找歌单',
              icon: Icons.library_music_rounded,
              color: const Color(0xFF64345E),
              onTap: () => onCategory(SearchKind.playlists),
            ),
          ),
        ],
      ),
    ],
  );
}

class _SearchCategory extends StatelessWidget {
  const _SearchCategory({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(11),
    child: ColoredBox(
      color: color,
      child: KgGlassAction(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -12,
              bottom: -15,
              child: ExcludeSemantics(
                child: Transform.rotate(
                  angle: 0.25,
                  child: Icon(icon, size: 90, color: Colors.white24),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 90,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
