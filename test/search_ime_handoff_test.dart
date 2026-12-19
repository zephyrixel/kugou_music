import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/search/search_screen.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

Future<UiAppHarness> _start(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool reduceMotion = false,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetDevicePixelRatio();
    tester.view.resetPhysicalSize();
    tester.view.resetViewInsets();
  });
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  await tester.pumpWidget(
    harness.app(
      reduceMotion: reduceMotion,
      textScale: textScale,
      builder: (_, child) =>
          Directionality(textDirection: direction, child: child),
    ),
  );
  await tester.pumpAndSettle();
  harness.router.go('/search');
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _inset(WidgetTester tester, double bottom) async {
  tester.view.viewInsets = FakeViewPadding(bottom: bottom);
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('空搜索先展示可达入口，切歌单则聚焦原编辑器', (tester) async {
    await _start(tester, size: const Size(320, 568), textScale: 2);
    final editor = tester.state<EditableTextState>(find.byType(EditableText));
    final mode = find.text('找歌单');
    expect(mode.hitTestable(), findsOneWidget);
    expect(find.text('歌单').hitTestable(), findsNothing);
    expect(find.byTooltip('账号与会员').hitTestable(), findsNothing);
    await tester.tap(mode);
    await tester.pump();
    expect(editor.widget.focusNode.hasFocus, isTrue);
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editor),
    );
    expect(
      tester
          .widget<glass.GlassTextField>(find.byType(glass.GlassTextField))
          .placeholder,
      '搜索公开歌单',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'one search editor follows the IME and retains composition on rotate',
    (tester) async {
      final harness = await _start(tester);
      final field = find.byType(glass.GlassTextField);
      final editable = find.byType(EditableText);
      final originalEditor = tester.state<EditableTextState>(editable);
      final initial = tester.getRect(field);
      final mini = find.byKey(const ValueKey('mini-player-open'));
      expect(mini.hitTestable(), findsOneWidget);
      await tester.tap(field);
      await tester.pump();
      // Hardware focus / delayed keyboard must not move a visible entry.
      expect(tester.getRect(field), initial);
      expect(mini.hitTestable(), findsOneWidget);
      const input = TextEditingValue(
        text: '试听',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(input);
      await tester.pump();

      await _inset(tester, 48);
      expect(tester.getRect(field).top, greaterThan(initial.top));
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(find.byType(MusicTabBar), findsOneWidget);
      expect(mini.hitTestable(), findsNothing);
      await _inset(tester, 200);
      final firstDock = tester.getRect(field);
      expect(firstDock.bottom, closeTo(844 - 200 - 8, 1));
      await _inset(tester, 300);
      expect(tester.getRect(field).bottom, closeTo(firstDock.bottom - 100, 1));
      expect(find.byType(MusicTabBar), findsNothing);
      expect(find.byType(MiniPlayer), findsNothing);
      expect(field, findsOneWidget);
      expect(tester.state<EditableTextState>(editable), same(originalEditor));

      tester.view.physicalSize = const Size(568, 320);
      await _inset(tester, 248);
      expect(field.hitTestable(), findsOneWidget);
      expect(find.text('歌单').hitTestable(), findsOneWidget);
      expect(tester.state<EditableTextState>(editable), same(originalEditor));
      expect(originalEditor.widget.controller.value, input);
      tester.view.physicalSize = const Size(390, 844);
      await _inset(tester, 0);
      await tester.pumpAndSettle();
      // The library can grow the field when the clear action appears; the
      // editor should still return to its header anchor, not remain docked.
      final returned = tester.getRect(field);
      expect(returned.topLeft, initial.topLeft);
      expect(returned.width, initial.width);
      expect(field.hitTestable(), findsOneWidget);
      expect(mini.hitTestable(), findsOneWidget);
      expect(tester.state<EditableTextState>(editable), same(originalEditor));
      expect(originalEditor.widget.controller.value, input);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(originalEditor.widget.focusNode.hasFocus, isFalse);
      expect(harness.router.routeInformationProvider.value.uri.path, '/search');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android tablet sidebar switches branch and dismisses search IME',
    (tester) async {
      final harness = await _start(tester, size: const Size(980, 740));
      final field = find.byType(glass.GlassTextField);
      await tester.tap(field);
      await tester.pump();
      final editor = tester.state<EditableTextState>(find.byType(EditableText));
      expect(editor.widget.focusNode.hasFocus, isTrue);
      await _inset(tester, 290);
      final home = find.descendant(
        of: find.byType(MusicSidebar),
        matching: find.text('首页'),
      );
      expect(home.hitTestable(), findsOneWidget);
      await tester.tap(home);
      await tester.pumpAndSettle();
      expect(harness.router.routerDelegate.state.matchedLocation, '/');
      expect(editor.widget.focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  for (final (width, direction) in [
    (320.0, TextDirection.rtl),
    (320.0, TextDirection.ltr),
    (390.0, TextDirection.ltr),
  ]) {
    testWidgets(
      '${width.toInt()}×88 IME keeps a clickable mode and one editor ($direction)',
      (tester) async {
        final harness = await _start(
          tester,
          size: Size(width, 440),
          textScale: 2,
          reduceMotion: direction == TextDirection.rtl,
          direction: direction,
        );
        final field = find.byType(glass.GlassTextField);
        final editable = find.byType(EditableText);
        final editor = tester.state<EditableTextState>(editable);
        await tester.tap(field);
        await tester.pump();
        const input = TextEditingValue(
          text: '试听',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        );
        tester.testTextInput.updateEditingValue(input);
        await tester.pump();
        await _inset(tester, 352);
        final mode = find.byTooltip('歌曲搜索，切换到歌单搜索');
        expect(mode.hitTestable(), findsOneWidget);
        expect(field.hitTestable(), findsOneWidget);
        final modeBounds = tester.getRect(mode);
        final editBounds = tester.getRect(field);
        expect(modeBounds.overlaps(editBounds), isFalse);
        expect(modeBounds.shortestSide, greaterThanOrEqualTo(48));
        if (direction == TextDirection.rtl) {
          expect(modeBounds.center.dx, lessThan(editBounds.center.dx));
        } else {
          expect(modeBounds.center.dx, greaterThan(editBounds.center.dx));
        }
        await tester.tap(mode);
        await tester.pump();
        expect(find.byTooltip('歌单搜索，切换到歌曲搜索'), findsOneWidget);
        expect(tester.state<EditableTextState>(editable), same(editor));
        expect(editor.widget.controller.value, input);
        expect(editor.widget.focusNode.hasFocus, isTrue);

        expect(await tester.binding.handlePopRoute(), isTrue);
        await _inset(tester, 0);
        await tester.pumpAndSettle();
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(harness.router.routerDelegate.state.matchedLocation, '/search');
        expect(editor.widget.focusNode.hasFocus, isFalse);
        expect(find.text('歌单').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      variant: const TargetPlatformVariant({TargetPlatform.android}),
    );
  }

  testWidgets('desktop search remains anchored in the header', (tester) async {
    await _start(tester);
    final field = find.byType(glass.GlassTextField);
    expect(find.byKey(const ValueKey('search-input-handoff')), findsNothing);
    final initial = tester.getRect(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(tester.getRect(field), initial);
    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: const TargetPlatformVariant({TargetPlatform.linux}));
}
