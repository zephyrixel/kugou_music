import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/track_swipe.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'glass deforms on touch and returns on cancellation without moving hit targets',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: KgGlass(
                interactive: true,
                child: TextButton(onPressed: () {}, child: const Text('打开')),
              ),
            ),
          ),
        ),
      );
      final target = find.text('打开');
      final geometry = tester.getRect(target);
      final transform = find.byKey(const ValueKey('glass-gel-transform'));
      final gesture = await tester.startGesture(geometry.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final matrix = tester.widget<Transform>(transform).transform;
      expect(matrix.entry(0, 0), greaterThan(1));
      expect(matrix.entry(1, 1), lessThan(1));
      expect(target.hitTestable(), findsOneWidget);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getRect(target), geometry);
      expect(
        tester.widget<Transform>(transform).transform.isIdentity(),
        isTrue,
      );
    },
  );

  testWidgets(
    'glass popup grows from its trigger, chooses an item, and closes in place',
    (tester) async {
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: KgGlassMenuButton<int>(
                tooltip: '控制菜单',
                onSelected: (value) => selected = value,
                itemBuilder: (_) => const [
                  KgGlassMenuItem(value: 1, label: '选项甲'),
                  KgGlassMenuItem(value: 2, label: '选项乙'),
                ],
              ),
            ),
          ),
        ),
      );
      final anchor = tester.getRect(find.byType(KgGlassMenuButton<int>));
      final bubble = find.byKey(const ValueKey('glass-popup-bubble'));
      final glyph = find.byIcon(Icons.more_horiz_rounded);
      final glyphPosition = tester.getCenter(glyph);
      double strength() => tester.widget<KgGlass>(bubble).strength;
      await tester.tap(find.byTooltip('控制菜单'));
      await tester.pump();
      expect(tester.getSize(bubble).width, closeTo(anchor.width, 1));
      expect(strength(), 0);
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getSize(bubble).width, greaterThan(anchor.width));
      await tester.pumpAndSettle();
      final fullSize = tester.getSize(bubble);
      expect(strength(), 1);
      expect(glyph, findsOneWidget);
      expect(tester.getCenter(glyph), glyphPosition);
      expect(fullSize.width, closeTo(206, 1));
      expect(tester.getTopRight(bubble).dx, lessThan(anchor.right));
      await tester.tap(find.text('选项乙'));
      await tester.pump();
      expect(bubble, findsOneWidget);
      final tail = <double>[];
      for (var frame = 0; frame < 50; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(glyph, findsOneWidget);
        expect(tester.getCenter(glyph), glyphPosition);
        if (bubble.evaluate().isEmpty) break;
        tail.add(strength());
      }
      expect(
        tail.where((value) => value > 0 && value < 1).length,
        greaterThan(2),
      );
      for (var i = 1; i < tail.length; i++) {
        expect(tail[i], lessThanOrEqualTo(tail[i - 1]));
      }
      expect(tail.last, lessThan(0.01));
      expect(selected, 2);
      expect(bubble, findsNothing);
    },
  );

  testWidgets('dismissal interrupts opening without a geometry jump', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: KgGlassMenuButton<int>(
              tooltip: '打开菜单',
              onSelected: (_) => selected++,
              itemBuilder: (_) => const [
                KgGlassMenuItem(value: 1, label: '选项甲'),
                KgGlassMenuItem(value: 2, label: '选项乙'),
              ],
            ),
          ),
        ),
      ),
    );
    final button = find.byTooltip('打开菜单');
    final menu = find.byKey(const ValueKey('glass-popup-bubble'));
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    final atDismissal = tester.getRect(menu);
    final strength = tester.widget<KgGlass>(menu).strength;
    Navigator.of(tester.element(button)).pop();
    await tester.pump();
    expect(tester.getRect(menu), atDismissal);
    expect(tester.widget<KgGlass>(menu).strength, strength);
    await tester.pump(const Duration(milliseconds: 8));
    // Live velocity lets the material coast briefly in the old direction.
    expect(tester.getSize(menu).width, greaterThan(atDismissal.width));
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(selected, 0);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
    final bubble = find.byKey(const ValueKey('glass-popup-bubble'));
    await tester.tap(trigger);
    await tester.pump();
    await tester.pump();
    expect(tester.getSize(bubble).width, 206);
    expect(find.byKey(const ValueKey('glass-gel-transform')), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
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
      Offset tab(String name) => tester.getCenter(find.byTooltip(name));
      final origin = harness.router.routeInformationProvider.value.uri.path;
      final start = tab('首页');
      final target = tab('资料库');
      var pointer = await tester.startGesture(start);
      await pointer.moveTo(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(harness.router.routeInformationProvider.value.uri.path, origin);
      expect(tab('首页'), start);
      expect(tab('资料库'), target);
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
      Offset tab(String text) => tester.getCenter(find.byTooltip(text));
      String path() => app.router.routeInformationProvider.value.uri.path;
      final home = tab('首页');
      final radio = tab('电台');
      final library = tab('资料库');
      final lens = find.byKey(const ValueKey('tab-lens-face'));
      for (final delay in [100, 500, 700, 1500]) {
        final finger = await tester.startGesture(home);
        await tester.pump(Duration(milliseconds: delay));
        await finger.moveTo(library);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 130));
        expect(tester.getCenter(lens).dx, closeTo(library.dx, 14));
        expect(path(), MusicDestination.home.path);
        await finger.cancel();
        await tester.pumpAndSettle();
      }
      final first = await tester.startGesture(home, pointer: 1);
      final second = await tester.startGesture(library, pointer: 2);
      await second.moveTo(radio);
      await second.up();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.getCenter(lens).dx, closeTo(home.dx, 1));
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

  testWidgets('real dock paints focus over selected and unselected labels', (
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
    final ring = find.byKey(const ValueKey('dock-keyboard-focus'));
    for (final name in ['首页', '搜索']) {
      final control = find.byTooltip(name);
      final label = find.descendant(of: control, matching: find.text(name));
      Focus.of(tester.element(label)).requestFocus();
      await tester.pumpAndSettle();
      expect(ring, findsOneWidget);
      expect(tester.getRect(ring).center, tester.getRect(control).center);

      // The ring must be a sibling above the paint-only capsule, not inside
      // the row that is clipped out of it.
      final selection = find.byType(KgLiquidSelection);
      expect(find.descendant(of: selection, matching: ring), findsOneWidget);
      expect(find.descendant(of: control, matching: ring), findsNothing);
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
      final home = tester.getCenter(find.byTooltip('首页'));
      final library = find.byTooltip('资料库');
      final position = tester.getCenter(library);
      expect(position.dx, lessThan(home.dx));
      final finger = await tester.startGesture(home);
      await finger.moveTo(position);
      await finger.up();
      await tester.pumpAndSettle();
      expect(app.router.routeInformationProvider.value.uri.path, '/library');
      final search = find.descendant(
        of: find.byTooltip('搜索'),
        matching: find.text('搜索'),
      );
      Focus.of(tester.element(search)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(app.router.routeInformationProvider.value.uri.path, '/search');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('real dock breathes while held without changing its tab target', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final tray = find.byKey(const ValueKey('dock-tray'));
    final home = find.byTooltip('首页').hitTestable();
    final discover = find.byTooltip('发现').hitTestable();
    final lens = find.byKey(const ValueKey('tab-lens-face'));
    for (final reduced in [false, true]) {
      await tester.pumpWidget(app.app(reduceMotion: reduced));
      await tester.pumpAndSettle();
      final bounds = tester.getRect(tray);
      final touch = tester.getRect(home);
      final finger = await tester.startGesture(touch.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 42));
      final arriving = tester.getRect(tray);
      await tester.pump(const Duration(milliseconds: 355));
      final held = tester.getRect(tray);
      if (reduced) {
        expect(held, bounds);
      } else {
        expect(arriving.width, greaterThan(bounds.width));
        expect(held.width, greaterThan(arriving.width));
        expect(held.height, greaterThan(bounds.height));
        expect(held.center, bounds.center);
      }
      expect(tester.getRect(home), touch);
      final place = tester.getCenter(discover);
      await finger.moveTo(place);
      await tester.pump(const Duration(milliseconds: 100));
      await finger.moveTo(touch.center);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(home), touch);
      final heldBeforeCancel = tester.getRect(tray);
      await finger.cancel();
      await tester.pump();
      expect(tester.getRect(tray), heldBeforeCancel);
      final rebound = await tester.startGesture(tester.getCenter(lens));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(tray).width, greaterThanOrEqualTo(bounds.width));
      await rebound.cancel();
      await tester.pumpAndSettle();
      expect(tester.getRect(tray), bounds);
      expect(tester.getRect(home), touch);
      expect(app.router.routeInformationProvider.value.uri.path, '/');
    }
  });

  testWidgets('tab lens keeps its silhouette at release and can be regrabbed', (
    tester,
  ) async {
    final surface = GlobalKey();
    final selected = ValueNotifier<int>(0);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: surface,
            child: ColoredBox(
              color: Colors.black,
              child: SizedBox(
                width: 320,
                height: 56,
                child: ValueListenableBuilder<int>(
                  valueListenable: selected,
                  builder: (context, index, child) => KgLiquidSelection(
                    selectedIndex: index,
                    count: 5,
                    onSelected: (index) => selected.value = index,
                    fill: Colors.red,
                    child: const ColoredBox(color: Colors.transparent),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Future<({int width, double center})> outline() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(surface),
      );
      final shape = await tester.runAsync(() async {
        final image = boundary.toImageSync();
        try {
          final rgba = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final y = image.height ~/ 2;
          final pixels = [
            for (var x = 0; x < image.width; x++)
              if (rgba.getUint8((y * image.width + x) * 4) > 32) x,
          ];
          return (
            width: pixels.last - pixels.first + 1,
            center: (pixels.first + pixels.last) / 2,
          );
        } finally {
          image.dispose();
        }
      });
      return shape!;
    }

    final rect = tester.getRect(find.byKey(surface));
    final first = Offset(rect.left + 32, rect.center.dy);
    final resting = await outline();
    final drag = await tester.startGesture(first);
    await drag.moveBy(const Offset(169, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 85));
    final held = await outline();
    expect(held.width, greaterThan(resting.width + 8));
    await drag.up();
    await tester.pump();
    expect(selected.value, 3);
    final released = await outline();
    expect(released.width, closeTo(held.width, 1));
    expect(released.center, closeTo(held.center, 1));
    await tester.pumpAndSettle();

    selected.value = 4;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    final inFlight = await outline();
    final pickup = await tester.startGesture(
      Offset(rect.left + inFlight.center, rect.center.dy),
    );
    await pickup.moveBy(const Offset(-24, 0));
    await pickup.moveBy(const Offset(-10, 0));
    await tester.pump();
    final caught = await outline();
    expect(caught.center, closeTo(inFlight.center, 1));
    await tester.pump(const Duration(milliseconds: 80));
    final captured = await outline();
    expect(captured.center - inFlight.center, inInclusiveRange(-36, -7));
    await pickup.cancel();
    await tester.pumpAndSettle();
    expect(selected.value, 4);
  });

  testWidgets('solid lens tints only the covered part of a label', (
    tester,
  ) async {
    final surface = GlobalKey();
    const accent = Color(0xFF0068D7);
    var selected = 0;
    Widget label(Color color) => Stack(
      children: [
        Positioned(
          left: 100,
          width: 80,
          top: 36,
          height: 8,
          child: ColoredBox(color: color),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: surface,
            child: SizedBox(
              width: 288,
              height: 80,
              child: KgLiquidSelection(
                selectedIndex: 0,
                count: 3,
                fill: Colors.transparent,
                optics: false,
                accentInk: (color: accent, child: label(accent)),
                onSelected: (value) => selected = value,
                labels: label(Colors.white),
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        ),
      ),
    );
    final face = find.byKey(const ValueKey('tab-lens-face'));
    final bounds = tester.getRect(find.byKey(surface));
    final finger = await tester.startGesture(tester.getCenter(face));
    await finger.moveBy(const Offset(32, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final edge = (tester.getRect(face).right - bounds.left).floor();
    expect(edge, inInclusiveRange(110, 170));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(surface),
    );
    final colors = await tester.runAsync(() async {
      final image = boundary.toImageSync();
      try {
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        Color at(int x) {
          final start = (image.width * 40 + x) * 4;
          return Color.fromARGB(
            rgba.getUint8(start + 3),
            rgba.getUint8(start),
            rgba.getUint8(start + 1),
            rgba.getUint8(start + 2),
          );
        }

        return (at(edge - 6), at(edge + 6));
      } finally {
        image.dispose();
      }
    });
    expect(colors, (accent, Colors.white));
    expect(selected, 0);
    expect(find.byType(KgGlassBackdrop), findsNothing);
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(selected, 0);
  });

  testWidgets('holding across reversals lifts and reshapes the lens', (
    tester,
  ) async {
    var selected = 0;
    final reduce = ValueNotifier<bool>(false);
    addTearDown(reduce.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: reduce,
          builder: (context, reduced, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: Center(
              child: SizedBox(
                width: 340,
                height: 60,
                child: KgLiquidSelection(
                  selectedIndex: 0,
                  count: 5,
                  fill: Colors.red,
                  optics: false,
                  onSelected: (value) => selected = value,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final face = find.byKey(const ValueKey('tab-lens-face'));
    Rect lens() => tester.getRect(face);
    final resting = lens();
    final finger = await tester.startGesture(resting.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final raised = lens();
    expect(raised.width, greaterThan(resting.width + 12));
    expect(raised.top, lessThan(resting.top - 6));
    expect(raised.bottom, greaterThan(resting.bottom + 6));

    Future<void> move(int time, double dx) async {
      await finger.moveBy(
        Offset(dx, 0),
        timeStamp: Duration(milliseconds: time),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }

    await move(116, 36);
    await move(132, 34);
    await move(148, 34);
    await tester.pump(const Duration(milliseconds: 86));
    final right = lens();
    expect(right.center.dy, lessThan(raised.center.dy - 2));
    await move(244, -32);
    await move(260, -32);
    await move(276, -32);
    final rebound = lens();
    await tester.pump(const Duration(milliseconds: 115));
    final left = lens();
    expect(rebound.width, greaterThan(left.width + 1));
    expect(left.center.dx, lessThan(right.center.dx - 40));
    expect(right.height, closeTo(left.height, 0.001));
    expect(selected, 0);
    expect(find.byKey(const ValueKey('tab-lens-refraction')), findsNothing);
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(lens(), resting);

    reduce.value = true;
    await tester.pumpAndSettle();
    final still = await tester.startGesture(resting.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(lens(), resting);
    await still.cancel();
  });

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
      await tester.enterText(find.byType(TextField), '海');
      await tester.pump(const Duration(milliseconds: 550));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final action = find.byTooltip('更多操作').first;
      expect(action.hitTestable(), findsOneWidget);
      final tile = find
          .ancestor(of: action, matching: find.byType(ListTile))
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
      await tester.tap(find.byTooltip('展开导航'));
      await tester.pumpAndSettle();
      expect(tester.getRect(player), before);
      expect(find.byType(MusicTabBar), findsOneWidget);
      expect(find.byTooltip('下一首'), findsOneWidget);
    },
  );
}
