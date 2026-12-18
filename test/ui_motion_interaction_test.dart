import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/search/search_screen.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_repository.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/features/library/library_collection_screen.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_favorite_button.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('favorite count changes retain scroll; only favorites refresh', (
    tester,
  ) async {
    final songs = List.generate(
      120,
      (index) => Song(
        id: 'favorite-$index',
        title: '收藏 $index',
        hashes: const AudioHashes(),
      ),
    );
    final updates = StreamController<LibraryPlaylistWindow>.broadcast();
    addTearDown(updates.close);
    final harness = await UiAppHarness.create(
      songs: songs,
      playlists: const [
        Playlist(
          localId: 'favorites',
          name: '我喜欢',
          isPrivate: false,
          isMyFavorite: true,
          isDefaultCollect: false,
          count: 120,
          tracksLoaded: true,
        ),
      ],
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(playlistWindow: updates.stream));
    harness.router.go('/library/favorites');
    await tester.pumpAndSettle();
    updates.add(LibraryPlaylistWindow(songs, contiguousTracks: 120));
    await tester.pumpAndSettle();

    final list = find.byKey(
      const PageStorageKey(PlaybackQueueOriginKind.favorites),
    );
    final scrollable = find.descendant(
      of: list,
      matching: find.byType(Scrollable),
    );
    await tester.drag(list, const Offset(0, -980));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(position, greaterThan(500));
    updates.add(
      LibraryPlaylistWindow(songs.take(119).toList(), contiguousTracks: 119),
    );
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scrollable).position.pixels, position);

    updates.add(const LibraryPlaylistWindow.empty());
    await tester.pumpAndSettle();
    expect(find.text('刷新收藏'), findsOneWidget);
    harness.router.go('/library/history');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(LibraryCollectionScreen),
        matching: find.byType(RefreshIndicator),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduce Motion makes app feedback readable on its first frame', (
    tester,
  ) async {
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: true));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).last);
    showAppMessage(context, '已加入下载队列');
    await tester.pump();
    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar).first);
    expect(snackBar.animation?.status, AnimationStatus.completed);
    expect(find.text('已加入下载队列').hitTestable(), findsOneWidget);
  });

  testWidgets('an unknown progress stays static without inventing a percent', (
    tester,
  ) async {
    final reduced = ValueNotifier(false);
    final semantics = tester.ensureSemantics();
    addTearDown(reduced.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: reduced,
          builder: (context, disabled, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: disabled),
            child: const Scaffold(
              body: Column(
                children: [
                  KgLinearProgress(label: '正在读取'),
                  KgLinearProgress(label: '已收到', value: 0.5),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final unknown = find.bySemanticsLabel('正在读取');
    final known = find.bySemanticsLabel('已收到');
    expect(unknown, findsOneWidget);
    expect(known, findsOneWidget);
    expect(tester.getSemantics(unknown).value, isEmpty);
    expect(tester.getSemantics(known).value, '50%');
    final fill = find.descendant(
      of: unknown,
      matching: find.byType(FractionallySizedBox),
    );
    expect(fill, findsOneWidget);
    final ink = find.descendant(of: fill, matching: find.byType(DecoratedBox));
    final start = tester.getTopLeft(ink);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(ink).dx, greaterThan(start.dx));

    reduced.value = true;
    await tester.pumpAndSettle();
    expect(unknown, findsOneWidget);
    expect(fill, findsNothing);
    expect(tester.getSemantics(unknown).value, isEmpty);
    expect(tester.getSemantics(known).value, '50%');
    final determinateFill = find.descendant(
      of: known,
      matching: find.byType(FractionallySizedBox),
    );
    expect(
      tester.widget<FractionallySizedBox>(determinateFill).widthFactor,
      0.5,
    );
    semantics.dispose();
  });

  testWidgets('departing content cannot receive taps or keyboard activation', (
    tester,
  ) async {
    final next = ValueNotifier(false);
    addTearDown(next.dispose);
    var oldCalls = 0;
    var newCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: next,
            builder: (context, changed, _) => KgStateTransition(
              child: changed
                  ? TextButton(
                      key: const ValueKey('new'),
                      onPressed: () => newCalls++,
                      child: const Text('新操作'),
                    )
                  : SizedBox(
                      key: const ValueKey('old'),
                      height: 160,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: TextButton(
                          autofocus: true,
                          onPressed: () => oldCalls++,
                          child: const Text('旧操作'),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final oldPosition = tester.getCenter(find.text('旧操作'));
    next.value = true;
    await tester.pump();
    await tester.tapAt(oldPosition);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(oldCalls, 0);
    expect(newCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid search category switches keep the latest results usable', (
    tester,
  ) async {
    final harness = await UiAppHarness.create(
      songs: List.generate(
        40,
        (index) => Song(
          id: 'song-$index',
          title: '歌曲 $index',
          hashes: const AudioHashes(),
        ),
      ),
      playlists: const [
        Playlist(
          localId: 'list',
          name: '海边歌单',
          isPrivate: false,
          isMyFavorite: false,
          isDefaultCollect: false,
        ),
      ],
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: false));
    harness.router.go('/library/playlists');
    await tester.pumpAndSettle();
    harness.router.go('/search');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '海');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    Finder mode(String label) => find
        .descendant(of: find.byType(SearchScreen), matching: find.text(label))
        .hitTestable();
    for (final category in ['歌单', '歌曲', '歌单', '歌曲']) {
      await tester.tap(mode(category));
      // Several switches intentionally land before the previous fade finishes.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();
    // The same playlist also exists in the retained library branch. Its hidden
    // Hero must not participate when opening the visible search result.
    await tester.tap(mode('歌单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('海边歌单').hitTestable());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    harness.router.pop();
    await tester.pumpAndSettle();
    await tester.tap(mode('歌曲'));
    await tester.pumpAndSettle();
    expect(find.text('歌曲 1').hitTestable(), findsOneWidget);
    expect(find.text('海边歌单').hitTestable(), findsNothing);
    await tester.drag(find.text('歌曲 1').hitTestable(), const Offset(0, -300));
    await tester.pumpAndSettle();
    final songList = find
        .byKey(const PageStorageKey('search-songs'))
        .hitTestable();
    double offset() => tester.widget<ListView>(songList).controller!.offset;
    final before = offset();
    expect(before, greaterThan(0));
    await tester.tap(mode('歌单'));
    await tester.pumpAndSettle();
    await tester.tap(mode('歌曲'));
    await tester.pumpAndSettle();
    expect(offset(), closeTo(before, 1));
    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    expect(find.text('找歌曲'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a shallow landscape viewport keeps search controls reachable', (
    tester,
  ) async {
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    tester.view.viewInsets = const FakeViewPadding(bottom: 248);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(harness.app());
    harness.router.go('/search');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
    final playlistMode = find.descendant(
      of: find.byType(SearchScreen),
      matching: find.text('歌单'),
    );
    await tester.ensureVisible(playlistMode);
    await tester.tap(playlistMode.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('搜索公开歌单'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'favorite feedback prevents duplicate writes and permits retry after failure',
    (tester) async {
      final repository = _PendingFavoriteRepository();
      final ids = StreamController<Set<String>>();
      addTearDown(ids.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryRepositoryProvider.overrideWithValue(repository),
            libraryReadyProvider.overrideWithValue(true),
            favoriteSongIdsProvider.overrideWith((ref) => ids.stream),
          ],
          child: MaterialApp(
            theme: buildKgTheme(),
            home: const Scaffold(
              body: SongFavoriteButton(
                song: Song(id: 'song', title: '歌曲', hashes: AudioHashes()),
              ),
            ),
          ),
        ),
      );
      ids.add({});
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('添加到我喜欢'));
      await tester.pump();
      await tester.tap(find.byTooltip('添加到我喜欢'));
      expect(repository.calls, 1);
      repository.pending.completeError(StateError('unavailable'));
      await tester.pumpAndSettle();
      repository.pending = Completer<void>();
      await tester.tap(find.byTooltip('添加到我喜欢'));
      expect(repository.calls, 2);
      ids.add({'song'});
      repository.pending.complete();
      await tester.pumpAndSettle();
      expect(find.byTooltip('取消喜欢'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _PendingFavoriteRepository extends Fake implements LibraryRepository {
  int calls = 0;
  Completer<void> pending = Completer<void>();

  @override
  Future<void> setFavorite(Song song, {required bool liked}) {
    calls++;
    return pending.future;
  }
}
