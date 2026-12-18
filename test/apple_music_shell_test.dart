import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_choice_tabs.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('all five destinations keep one persistent playback surface', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    final bar = find.byType(MusicTabBar);
    for (final tab in MusicDestination.values) {
      expect(
        find.descendant(of: bar, matching: find.bySemanticsLabel(tab.label)),
        findsOneWidget,
      );
    }
    final player = tester.state(find.byType(MiniPlayer));
    final item = harness.handler.mediaItem.value;
    for (final tab in MusicDestination.values) {
      await tester.tap(
        find.descendant(
          of: find.byType(MusicTabBar),
          matching: find.byTooltip(tab.label),
        ),
      );
      await tester.pumpAndSettle();
      expect(harness.router.routerDelegate.state.uri.path, tab.path);
      expect(tester.state(find.byType(MiniPlayer)), same(player));
      expect(harness.handler.mediaItem.value, same(item));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact chrome keeps aligned surfaces and full hit targets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    final tabBar = find.byType(MusicTabBar);
    final bar = tester.getRect(
      find.descendant(of: tabBar, matching: find.byType(KgGlass)),
    );
    final mini = tester.getRect(find.byType(MiniPlayer));
    expect(bar.size, const Size(350, 61));
    expect(mini.width, closeTo(350, 0.001));
    expect(mini.height, closeTo(48, 0.001));
    expect(mini.left, closeTo(bar.left, 0.001));
    expect(bar.top - mini.bottom, closeTo(9, 0.001));
    expect(
      tester.getSize(find.byTooltip('下一首')).shortestSide,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(
      find.descendant(of: tabBar, matching: find.byTooltip('搜索')),
    );
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    final emptySize = tester.getSize(field);
    expect(emptySize.height, closeTo(48, 0.001));
    await tester.enterText(field, '海');
    await tester.pumpAndSettle();
    expect(tester.getSize(field), emptySize);
    final scopes = find.byWidgetPredicate((w) => w is KgChoiceTabs);
    expect(tester.getSize(scopes).height, greaterThanOrEqualTo(48));
    expect(find.byTooltip('清空搜索').hitTestable(), findsOneWidget);
  });

  testWidgets('gesture can take over before the player entrance settles', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create(
      songs: [
        Song(
          id: 'artwork-fixture',
          title: '封面过渡',
          artist: '示例',
          album: '示例',
          artworkUrl: 'file:///missing-artwork-fixture.jpg',
          durationSecs: 240,
          hashes: AudioHashes(standard: 'artwork-fixture'),
        ),
      ],
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 115));
    final fade = find.byKey(const ValueKey('immersive-artwork-fade'));
    // The overlay, not the hidden destination, must paint the fade midflight.
    expect(fade, findsOneWidget);
    expect(find.ancestor(of: fade, matching: find.byType(Hero)), findsNothing);
    final grab = find.byKey(const ValueKey('player-grabber'));
    final before = tester.getCenter(grab);
    final gesture = await tester.startGesture(before);
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 36));
    await tester.pump();
    expect(tester.getCenter(grab).dy, greaterThan(before.dy));
    expect(fade, findsOneWidget);
    expect(find.ancestor(of: fade, matching: find.byType(Hero)), findsNothing);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(find.byType(PlayerScreen), findsOneWidget);
    expect(
      find.ancestor(of: fade, matching: find.byType(Hero)),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('收起播放器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(fade, findsOneWidget);
    expect(find.ancestor(of: fade, matching: find.byType(Hero)), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(PlayerScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('player sheet narrows to the measured dock on close', (
    tester,
  ) async {
    const viewport = Size(390, 844);
    await tester.binding.setSurfaceSize(viewport);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: false));
    await tester.pumpAndSettle();

    final open = find.byKey(const ValueKey('mini-player-open'));
    final dock = find.byType(MiniPlayer);
    final before = tester.getRect(dock);
    await tester.tap(open);
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('player-dock-return'));
    final player = find.byType(PlayerScreen);
    Rect clip() =>
        tester.widget<ClipRRect>(surface).clipper!.getClip(viewport).outerRect;
    expect(clip(), Offset.zero & viewport);

    await tester.tap(find.byTooltip('收起播放器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 105));
    final route = ModalRoute.of(tester.element(player))!;
    final progress = route.animation!.value;
    final result = clip();
    final expected = Rect.lerp(before, Offset.zero & viewport, progress)!;
    expect(result.left, closeTo(expected.left, 0.001));
    expect(result.top, closeTo(expected.top, 0.001));
    expect(result.width, lessThan(viewport.width));
    expect(find.byTooltip('更多播放操作').hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(player, findsNothing);
    expect(tester.getRect(dock), before);
    expect(open.hitTestable(), findsOneWidget);

    expect(
      PlayerDockFrame.resolve([
        before.left,
        before.top,
        before.width,
        before.height,
        390,
        844,
      ], const Size(844, 390)),
      isNull,
    );
  });

  testWidgets('wide sidebar keeps destinations and dock aligned', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    final sidebar = find.byType(MusicSidebar);
    final mini = find.byType(MiniPlayer);
    expect(sidebar, findsOneWidget);
    expect(find.byType(MusicTabBar), findsNothing);
    expect(tester.getRect(sidebar).height, 800);
    final miniPlayer = tester.state(mini);
    for (final tab in MusicDestination.values) {
      final label = find.descendant(
        of: sidebar,
        matching: find.byKey(ValueKey(tab)),
      );
      expect(label, findsOneWidget);
      expect(tester.getSize(label).height, greaterThanOrEqualTo(48));
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(harness.router.routerDelegate.state.uri.path, tab.path);
      expect(tester.state(mini), same(miniPlayer));
      expect(
        tester.getRect(mini).left,
        greaterThan(tester.getRect(sidebar).right),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('short wide window scrolls focus at 2x text size', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(840, 270));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    try {
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(textScale: 2));
      await tester.pumpAndSettle();

      final sidebar = find.byType(MusicSidebar);
      expect(sidebar, findsOneWidget);
      final search = find.byKey(const ValueKey(MusicDestination.search));
      // Begin in the sidebar's group; tabs must scroll the clipped final row
      // into view, not skip it or move focus to the content pane prematurely.
      final firstLabel = find.descendant(
        of: sidebar,
        matching: find.text(MusicDestination.home.label),
      );
      Focus.of(tester.element(firstLabel)).requestFocus();
      await tester.pumpAndSettle();
      for (final destination in MusicDestination.values.skip(1)) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final label = find.descendant(
          of: sidebar,
          matching: find.text(destination.label),
        );
        expect(Focus.of(tester.element(label)).hasFocus, isTrue);
      }
      expect(search.hitTestable(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(harness.router.routerDelegate.state.uri.path, '/search');
      expect(
        tester.getSemantics(search),
        matchesSemantics(
          label: '搜索',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('reduced transparency preserves controls without a backdrop', (
    tester,
  ) async {
    Future<void> render(bool solid) => tester.pumpWidget(
      MaterialApp(
        home: KgGlassSettings(
          solid: solid,
          child: Center(
            child: KgGlass(
              child: TextButton(onPressed: () {}, child: const Text('操作')),
            ),
          ),
        ),
      ),
    );
    await render(false);
    expect(find.byType(KgGlassBackdrop), findsOneWidget);
    await render(true);
    expect(find.byType(KgGlassBackdrop), findsNothing);
    expect(find.text('操作').hitTestable(), findsOneWidget);
  });
}
