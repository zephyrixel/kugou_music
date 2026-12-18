import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/features/player/mini_player.dart';

import 'support/ui_app_harness.dart';

Future<UiAppHarness> _start(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(() {
    tester.view.resetDevicePixelRatio();
    tester.view.resetPhysicalSize();
    tester.view.resetViewInsets();
  });
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  await tester.pumpWidget(harness.app(reduceMotion: false));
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
  testWidgets(
    'one search editor follows the IME and retains composition on rotate',
    (tester) async {
      final harness = await _start(tester);
      final field = find.byType(TextField);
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
      expect(tester.getRect(field), initial);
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

  testWidgets('desktop search remains anchored in the header', (tester) async {
    await _start(tester);
    final field = find.byType(TextField);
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
