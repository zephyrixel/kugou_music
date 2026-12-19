import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('library details cover the old rows throughout push and pop', (
    tester,
  ) async {
    _mobileViewport(tester);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final frame = GlobalKey();
    await tester.pumpWidget(
      app.app(
        reduceMotion: false,
        theme: buildKgTheme(brightness: Brightness.dark),
        builder: (_, child) => RepaintBoundary(key: frame, child: child),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('资料库').hitTestable().first);
    await tester.pumpAndSettle();
    final recent = find.text('最近播放').hitTestable();
    expect(recent, findsOneWidget);
    final oldRow = tester.getRect(recent);
    Future<int> ink() async {
      final photo = await tester.runAsync(() async {
        final image =
            await (frame.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        try {
          return (
            width: image.width,
            bytes: (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!,
          );
        } finally {
          image.dispose();
        }
      });
      final bytes = photo!.bytes;
      var white = 0;
      for (var y = oldRow.top.floor(); y < oldRow.bottom.ceil(); y++) {
        for (var x = oldRow.left.floor(); x < oldRow.right.ceil(); x++) {
          final i = 4 * (y * photo.width + x);
          if (bytes.getUint8(i) > 170 &&
              bytes.getUint8(i + 1) > 170 &&
              bytes.getUint8(i + 2) > 170) {
            white++;
          }
        }
      }
      return white;
    }

    final oldInk = await ink();
    expect(oldInk, greaterThan(30), reason: 'Measure the actual old row.');
    for (final title in ['歌单', '我喜欢']) {
      await tester.tap(find.text(title).hitTestable().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getRect(_movingPage).left, greaterThan(oldRow.right));
      expect(
        await ink(),
        greaterThan(oldInk / 2),
        reason: 'The uncovered old page is still visible during parallax.',
      );
      await tester.pump(const Duration(milliseconds: 360));
      expect(
        tester.getRect(_movingPage).left,
        inInclusiveRange(1, oldRow.left),
      );
      expect(await ink(), lessThan(oldInk / 10), reason: '$title push');
      await tester.pumpAndSettle();
      expect(await ink(), lessThan(oldInk / 10), reason: '$title settled');

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(
        tester.getRect(_movingPage).left,
        inInclusiveRange(1, oldRow.left),
      );
      expect(await ink(), lessThan(oldInk / 10), reason: '$title pop');
      await tester.pumpAndSettle();
      expect(await ink(), oldInk, reason: 'Previous page really returns.');
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('RTL detail reverses from its current position on system back', (
    tester,
  ) async {
    _mobileViewport(tester);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    await tester.pumpWidget(
      app.app(
        reduceMotion: false,
        theme: buildKgTheme(brightness: Brightness.light),
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('资料库').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('歌单').hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 145));
    final before = tester.getRect(_movingPage);
    expect(before.left, inInclusiveRange(-350, -40));
    expect(before.top, 0);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(tester.getRect(_movingPage).left, closeTo(before.left, 1));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getRect(_movingPage).left, lessThan(before.left));
    await tester.pumpAndSettle();
    expect(app.router.routerDelegate.state.uri.path, '/library');
    expect(find.text('最近播放').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the library route owns interactive back and cancellation', (
    tester,
  ) async {
    _mobileViewport(tester);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    await tester.pumpWidget(app.app(reduceMotion: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('资料库').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('歌单').hitTestable().first);
    await tester.pumpAndSettle();

    final route = ModalRoute.of(tester.element(_movingPage));
    expect(route, isA<glass.GlassPageRoute<void>>());
    expect((route! as PageRoute<void>).allowSnapshotting, isFalse);

    final cancel = await tester.startGesture(const Offset(2, 410));
    await cancel.moveBy(const Offset(32, 0));
    await tester.pump(const Duration(milliseconds: 60));
    await cancel.moveBy(const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(_movingPage).left, greaterThan(50));
    await cancel.cancel();
    await tester.pumpAndSettle();
    expect(app.router.routerDelegate.state.uri.path, '/library/playlists');
    expect(tester.getRect(_movingPage).topLeft, Offset.zero);

    final finish = await tester.startGesture(const Offset(2, 410));
    await finish.moveBy(const Offset(32, 0));
    await tester.pump(const Duration(milliseconds: 60));
    await finish.moveBy(const Offset(240, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(_movingPage).left, greaterThan(195));
    await finish.up();
    await tester.pumpAndSettle();
    expect(app.router.routerDelegate.state.uri.path, '/library');
    expect(find.text('最近播放').hitTestable(), findsOneWidget);
  });

  testWidgets('reduced motion opens the detail at its final position', (
    tester,
  ) async {
    _mobileViewport(tester);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    await tester.pumpWidget(app.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('资料库').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('歌单').hitTestable().first);
    await tester.pump();
    expect(tester.getRect(_movingPage).topLeft, Offset.zero);
    expect(app.router.routerDelegate.state.uri.path, '/library/playlists');
    expect(find.text('最近播放').hitTestable(), findsNothing);
  });
}

Finder get _movingPage => find.byKey(const ValueKey('content-route-surface'));

void _mobileViewport(WidgetTester tester) {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
}
