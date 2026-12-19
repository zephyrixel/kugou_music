import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('log route uses one glass picker for each selection', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    harness.router.go('/account/settings');
    await tester.pumpAndSettle();
    final entry = find.text('诊断与日志');
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(harness.router.routerDelegate.state.uri.path, '/account/logs');

    final menu = find.byType(GlassMenuItem);
    Finder item(String label) =>
        find.descendant(of: menu, matching: find.text(label));
    final recording = find.byTooltip('选择记录等级');
    await tester.tap(recording);
    await tester.pumpAndSettle();
    expect(item('关闭'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is GlassMenuItem && widget.semanticsSelected == true,
      ),
      findsOneWidget,
    );
    await tester.tap(item('跟踪'));
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(find.text('启用跟踪日志？'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: recording, matching: find.text('信息')),
      findsOneWidget,
    );

    final source = find.byTooltip('选择来源');
    await tester.ensureVisible(source);
    final sourceFocus = Focus.of(
      tester.element(find.descendant(of: source, matching: find.text('全部'))),
    );
    expect(sourceFocus.hasFocus, isFalse);
    await tester.tap(source);
    await tester.pumpAndSettle();
    await tester.tap(item('Flutter'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: source, matching: find.text('Flutter')),
      findsOneWidget,
    );
    expect(sourceFocus.hasFocus, isFalse);

    final minimum = find.byTooltip('选择最低等级');
    await tester.ensureVisible(minimum);
    await tester.tap(minimum);
    await tester.pumpAndSettle();
    expect(item('关闭'), findsNothing);
    await tester.tap(item('错误'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: minimum, matching: find.text('错误')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: source, matching: find.text('Flutter')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text dark picker accepts keyboard and restores focus', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(
      harness.app(
        textScale: 2,
        theme: buildKgTheme(brightness: Brightness.dark),
      ),
    );
    harness.router.go('/account/logs');
    await tester.pumpAndSettle();
    final source = find.byTooltip('选择来源');
    await tester.ensureVisible(source);
    await tester.pumpAndSettle();
    final value = find.descendant(of: source, matching: find.text('全部'));
    final focus = Focus.of(tester.element(value));
    focus.requestFocus();
    await tester.pump();
    final menu = find.byType(GlassMenuItem);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(tester.widgetList<GlassMenuItem>(menu).map((item) => item.title), [
      '全部',
      'Flutter',
      'Native / SDK',
    ]);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    expect(value, findsOneWidget);
    expect(harness.router.routerDelegate.state.uri.path, '/account/logs');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(menu, findsNWidgets(3));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    expect(value, findsOneWidget);
    expect(harness.router.routerDelegate.state.uri.path, '/account/logs');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final flutterChoice = find.descendant(
      of: menu,
      matching: find.text('Flutter'),
    );
    final choiceFocus = Focus.of(tester.element(flutterChoice));
    for (var i = 0; i < 3 && !choiceFocus.hasPrimaryFocus; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(choiceFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    expect(
      find.descendant(of: source, matching: find.text('Flutter')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
