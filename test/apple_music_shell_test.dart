import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'support/ui_app_harness.dart';

Finder _tab(MusicDestination destination) =>
    find.bySemanticsIdentifier('kg-dock-${destination.name}');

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
    for (final tab in MusicDestination.values) {
      expect(_tab(tab), findsOneWidget);
      expect(
        tester.getSemantics(_tab(tab)),
        matchesSemantics(
          identifier: 'kg-dock-${tab.name}',
          label: tab.label,
          isButton: true,
          hasSelectedState: true,
          isSelected: tab == MusicDestination.home,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
    }
    final player = tester.state(find.byType(MiniPlayer));
    final item = harness.handler.mediaItem.value;
    for (final tab in MusicDestination.values) {
      await tester.tap(_tab(tab));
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

    final bar = tester.getRect(find.byType(GlassTabBar));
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
  });

  testWidgets('a minimized dock sits at the reading start in both directions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var expansions = 0;

    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              bottomNavigationBar: MusicTabBar(
                key: ValueKey(direction),
                selectedIndex: MusicDestination.library.index,
                minimized: true,
                density: 1,
                onExpand: () => expansions++,
                onDestinationSelected: (_) =>
                    fail('Compact dock changes route'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final compact = find.bySemanticsLabel('展开导航：资料库');
      expect(compact, findsOneWidget);
      final rect = tester.getRect(compact);
      expect(rect.width, closeTo(62, 0.01));
      final leading = direction == TextDirection.ltr
          ? rect.left
          : 390 - rect.right;
      expect(leading, closeTo(20, 0.01));
      await tester.tap(compact);
      await tester.pumpAndSettle();
    }
    expect(expansions, 2);
    expect(tester.takeException(), isNull);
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
      tester.getSemantics(
        find.descendant(of: sidebar, matching: find.bySemanticsLabel('搜索')),
      ),
      matchesSemantics(
        label: '搜索',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    expect(find.byType(GlassTextField).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reduced transparency uses the shader-free dock and still routes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      final bar = find.byType(GlassTabBar);
      expect(tester.widget<GlassTabBar>(bar).quality, isNull);

      await harness.settings.setReduceTransparency(true);
      await tester.pumpAndSettle();
      final solid = tester.widget<GlassTabBar>(bar);
      expect(solid.quality, GlassQuality.minimal);
      expect(solid.settings?.blur, 0);
      expect(solid.settings?.glassColor.a, 1);
      expect(solid.indicatorLens, IndicatorLensOptics.disabled);

      await tester.tap(_tab(MusicDestination.library));
      await tester.pumpAndSettle();
      expect(harness.router.routerDelegate.state.uri.path, '/library');
      expect(tester.takeException(), isNull);
    },
  );
}
