import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:kgmusic/features/search/search_screen.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('切换搜索标签时交互状态与实时玻璃都保持在原编辑器', (tester) async {
    await _start(tester);
    final search = find.byType(SearchScreen);
    final field = find.descendant(
      of: search,
      matching: find.byType(glass.GlassTextField),
    );
    await tester.tap(find.text('搜索').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(field.hitTestable(), findsOneWidget);
    expect(_fractionalAncestors(tester, field), isEmpty);
    await tester.pumpAndSettle();
    final editor = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    final saved = tester.state<EditableTextState>(editor);
    await tester.enterText(editor, '试听');
    await tester.pumpAndSettle();
    expect(saved.widget.focusNode.hasFocus, isTrue);
    const selection = TextSelection(baseOffset: 0, extentOffset: 1);
    saved.widget.controller.selection = selection;

    await tester.tap(find.text('电台').hitTestable());
    await tester.pump();
    expect(field, findsNothing);
    expect(saved.mounted, isTrue);
    expect(saved.widget.focusNode.hasFocus, isFalse);

    // Reverse while the previous tab's entrance is still running.
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tap(find.text('搜索').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    expect(_fractionalAncestors(tester, field), isEmpty);
    expect(tester.state<EditableTextState>(editor), same(saved));
    expect(saved.widget.controller.text, '试听');
    expect(saved.widget.controller.selection, selection);
    expect(saved.widget.focusNode.hasFocus, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('设置和重新登录从真实入口进场，玻璃不继承半透明层', (tester) async {
    final harness = await _start(tester);

    await tester.tap(find.byTooltip('账号与会员').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final settingsToolbar = find.byType(glass.GlassAppBar).hitTestable();
    expect(settingsToolbar, findsOneWidget);
    expect(_fractionalAncestors(tester, settingsToolbar), isEmpty);

    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(harness.router.routerDelegate.state.uri.path, '/account');

    harness.auth.expire();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    final login = find.byKey(const ValueKey('submit-sms-login'));
    expect(login.hitTestable(), findsOneWidget);
    expect(_fractionalAncestors(tester, login), isEmpty);
    await tester.pumpAndSettle();
    expect(harness.router.routerDelegate.state.uri.path, '/login');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<UiAppHarness> _start(WidgetTester tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(720, 1584);
  addTearDown(tester.view.reset);
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  await harness.settings.setGlassRendering(GlassRendering.premium);
  await tester.pumpWidget(harness.app(reduceMotion: false));
  await tester.pumpAndSettle();
  return harness;
}

// Premium sampling changes whenever an intermediate alpha wraps the field.
// Guard the composition boundary even on CI's non-shader renderer.
Iterable<double> _fractionalAncestors(WidgetTester tester, Finder descendant) =>
    tester
        .widgetList<Widget>(
          find.ancestor(
            of: descendant,
            matching: find.byWidgetPredicate(
              (widget) => widget is Opacity || widget is FadeTransition,
            ),
          ),
        )
        .map(
          (widget) => switch (widget) {
            Opacity(:final opacity) => opacity,
            FadeTransition(:final opacity) => opacity.value,
            _ => 1.0,
          },
        )
        .where((alpha) => alpha > 0 && alpha < 1);
