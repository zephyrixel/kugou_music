import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/track_swipe.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

Finder _tab(String name) => find
    .descendant(of: find.byType(glass.GlassTabBar), matching: find.text(name))
    .hitTestable()
    .first;

void main() {
  testWidgets(
    'official menu delivers a choice once; Escape cancels during opening',
    (tester) async {
      final chosen = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: KgGlassMenuButton<int>(
                tooltip: '打开菜单',
                onSelected: chosen.add,
                itemBuilder: (_) => const [
                  KgGlassMenuItem(value: 1, label: '选项甲'),
                  KgGlassMenuItem(value: 2, label: '选项乙'),
                ],
              ),
            ),
          ),
        ),
      );
      final trigger = find.byTooltip('打开菜单');
      final before = tester.getRect(trigger);
      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
      expect(find.text('选项甲'), findsNothing);
      expect(tester.getRect(trigger), before);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.text('选项乙'));
      await tester.pumpAndSettle();
      expect(chosen, [2]);
      expect(find.text('选项乙'), findsNothing);
    },
  );

  testWidgets('menu can be operated from a keyboard and dismissed', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: KgGlassMenuButton<int>(
              tooltip: '键盘菜单',
              initialValue: 1,
              onSelected: (value) => selected = value,
              itemBuilder: (_) => const [
                KgGlassMenuItem(value: 1, label: '选项甲'),
                KgGlassMenuItem(value: 2, label: '选项乙', enabled: false),
                KgGlassMenuItem(value: 3, label: '选项丙'),
              ],
            ),
          ),
        ),
      ),
    );
    final trigger = find.byTooltip('键盘菜单');
    final bubble = find.text('选项甲');
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(bubble, findsOneWidget);
    final target = Focus.of(tester.element(find.text('选项丙')));
    for (var i = 0; i < 4 && !target.hasPrimaryFocus; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(target.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, 3);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);
    expect(selected, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dragging the tab lens commits on release and cancellation keeps the old branch',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      Offset tab(String name) => tester.getCenter(_tab(name));
      final origin = harness.router.routeInformationProvider.value.uri.path;
      final start = tab('首页');
      final target = tab('资料库');
      var pointer = await tester.startGesture(start);
      await pointer.moveTo(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(harness.router.routeInformationProvider.value.uri.path, origin);
      await pointer.cancel();
      await tester.pumpAndSettle();
      expect(harness.router.routeInformationProvider.value.uri.path, origin);
      pointer = await tester.startGesture(start);
      await pointer.moveTo(target);
      await tester.pump(const Duration(milliseconds: 90));
      await pointer.up();
      await tester.pumpAndSettle();
      expect(
        harness.router.routeInformationProvider.value.uri.path,
        '/library',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'real dock: long hold, first touch wins, current drag is not a reselect',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      await tester.pumpWidget(app.app(reduceMotion: false));
      await tester.pumpAndSettle();
      Offset tab(String text) => tester.getCenter(_tab(text));
      String path() => app.router.routeInformationProvider.value.uri.path;
      final home = tab('首页');
      final radio = tab('电台');
      final library = tab('资料库');
      for (final delay in [100, 500, 700, 1500]) {
        final finger = await tester.startGesture(home);
        await tester.pump(Duration(milliseconds: delay));
        await finger.moveTo(library);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));
        expect(path(), MusicDestination.home.path);
        await finger.cancel();
        await tester.pumpAndSettle();
      }
      final first = await tester.startGesture(home, pointer: 1);
      final second = await tester.startGesture(library, pointer: 2);
      await second.moveTo(radio);
      await second.up();
      await tester.pump(const Duration(milliseconds: 120));
      expect(path(), MusicDestination.home.path);
      await first.cancel();
      await tester.pumpAndSettle();

      final fromUnselected = await tester.startGesture(library);
      await fromUnselected.moveTo(radio);
      await fromUnselected.up();
      await tester.pumpAndSettle();
      expect(path(), '/radio');
      final outside = await tester.startGesture(radio);
      await outside.moveTo(library.translate(0, -65));
      await outside.up();
      await tester.pumpAndSettle();
      expect(path(), '/radio');

      app.router.go('/library/favorites');
      await tester.pumpAndSettle();
      final back = await tester.startGesture(library);
      await back.moveTo(radio);
      await back.moveTo(library);
      await back.up();
      await tester.pumpAndSettle();
      expect(path(), '/library/favorites');
      await tester.tapAt(library);
      await tester.pumpAndSettle();
      expect(path(), '/library');
    },
  );

  testWidgets('real dock focuses selected and unselected labels', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final manager = FocusManager.instance;
    final oldMode = manager.highlightStrategy;
    manager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => manager.highlightStrategy = oldMode);
    await tester.pumpWidget(app.app());
    await tester.pumpAndSettle();
    for (final destination in [
      MusicDestination.home,
      MusicDestination.search,
    ]) {
      final control = find.bySemanticsIdentifier('kg-dock-${destination.name}');
      final focus = find
          .descendant(of: control, matching: find.byType(Focus))
          .first;
      tester.widget<Focus>(focus).focusNode!.requestFocus();
      await tester.pump();
      expect(tester.widget<Focus>(focus).focusNode!.hasFocus, isTrue);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(app.router.routeInformationProvider.value.uri.path, '/search');
  });

  testWidgets(
    'RTL dock keeps one keyboard activation and release uses the actual slot',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      await tester.pumpWidget(
        app.app(
          textScale: 2,
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child),
        ),
      );
      await tester.pumpAndSettle();
      final home = tester.getCenter(_tab('首页'));
      final library = _tab('资料库');
      final position = tester.getCenter(library);
      expect(position.dx, lessThan(home.dx));
      final finger = await tester.startGesture(home);
      await finger.moveTo(position);
      await finger.up();
      await tester.pumpAndSettle();
      expect(app.router.routeInformationProvider.value.uri.path, '/library');
      final search = _tab('搜索');
      Focus.of(tester.element(search)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(app.router.routeInformationProvider.value.uri.path, '/search');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a song row long press opens the contextual menu without starting playback',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false, textScale: 2));
      await tester.pumpAndSettle();
      harness.router.go('/search');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '海');
      await tester.pump(const Duration(milliseconds: 550));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final action = find.byTooltip('更多操作').first;
      expect(action.hitTestable(), findsOneWidget);
      final tile = find
          .ancestor(of: action, matching: find.byType(glass.GlassListTile))
          .first;
      await tester.longPressAt(tester.getCenter(tile));
      await tester.pumpAndSettle();
      expect(find.text('添加到歌单'), findsOneWidget);
      expect(harness.handler.playCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cancelled title swipe does not change the current song', (
    tester,
  ) async {
    var next = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TrackSwipe(
            onPrevious: () async {},
            onNext: () async => next++,
            child: const SizedBox(
              width: 280,
              height: 48,
              child: ColoredBox(color: Colors.black),
            ),
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.byType(TrackSwipe));
    Future<TestGesture> begin() async {
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(-28, 0));
      await tester.pump(const Duration(milliseconds: 32));
      await gesture.moveBy(const Offset(-76, 0));
      return gesture;
    }

    await (await begin()).cancel();
    await tester.pumpAndSettle();
    expect(next, 0);
    await (await begin()).up();
    await tester.pumpAndSettle();
    expect(next, 1);
  });

  testWidgets(
    'scrolling moves the same mini player inline and hides the extra button',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      final player = find.byType(MiniPlayer);
      final original = tester.state(player);
      final before = tester.getRect(player);
      await tester.dragFrom(const Offset(195, 350), const Offset(0, -300));
      await tester.pumpAndSettle();
      final after = tester.getRect(player);
      expect(tester.state(player), same(original));
      expect(after.left, greaterThan(before.left + 50));
      expect(after.top, greaterThan(before.top + 40));
      expect(find.byTooltip('下一首'), findsNothing);
      await tester.tap(find.bySemanticsLabel(RegExp('展开导航')));
      await tester.pumpAndSettle();
      expect(tester.getRect(player), before);
      expect(find.byType(MusicTabBar), findsOneWidget);
      expect(find.byTooltip('下一首'), findsOneWidget);
    },
  );
}
