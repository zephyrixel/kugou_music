import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name} playback is neutral and ink is legible', (
      tester,
    ) async {
      final colors = KgColors.forBrightness(brightness);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKgTheme(brightness: brightness),
          home: Scaffold(
            body: Center(
              child: KgGlassAction(
                kind: KgGlassActionKind.secondary,
                foregroundColor: colors.background,
                backgroundColor: colors.textPrimary,
                onPressed: () {},
                child: const Text('播放'),
              ),
            ),
          ),
        ),
      );
      final button = tester.widget<GlassButton>(find.byType(GlassButton));
      final face = button.color!;
      final ink = DefaultTextStyle.of(
        tester.element(find.text('播放')),
      ).style.color!;
      expect(face, colors.textPrimary);
      expect(ink, colors.background);
      expect(_contrast(ink, face), greaterThan(12));
      for (final surface in [
        colors.background,
        colors.surface,
        colors.elevated,
      ]) {
        expect(_contrast(colors.accent, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.textMuted, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.error, surface), greaterThanOrEqualTo(4.5));
      }
      expect(
        _contrast(colors.accentHighContrast, colors.elevated),
        greaterThan(_contrast(colors.accent, colors.elevated)),
      );
      expect(colors.selected.r, colors.selected.b);
    });
  }

  testWidgets('glass action handles keyboard and hold without a second tap', (
    tester,
  ) async {
    var taps = 0;
    var holds = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: KgGlassAction.icon(
              icon: const Icon(Icons.queue_music),
              tooltip: '播放队列',
              focusNode: focusNode,
              onPressed: () => taps++,
              onLongPress: () => holds++,
            ),
          ),
        ),
      ),
    );

    final action = find.byType(KgGlassAction);
    try {
      expect(find.bySemanticsLabel('播放队列'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    await tester.longPress(action);
    await tester.pumpAndSettle();
    expect(holds, 1);
    expect(taps, 0);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(taps, 1);
    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 2);
    expect(holds, 1);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'solid modes retain controls and remove filters, not their tint',
    (tester) async {
      for (final highContrast in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildKgTheme(brightness: Brightness.dark),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(highContrast: highContrast),
              child: KgGlassSettings(solid: !highContrast, child: child!),
            ),
            home: Scaffold(
              body: Row(
                children: [
                  for (final label in ['底栏', '迷你播放器', '菜单'])
                    KgGlassPanel(
                      child: KgGlassAction(
                        kind: KgGlassActionKind.secondary,
                        onPressed: () {},
                        child: Text(label),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(AdaptiveGlass), findsNothing);
        expect(find.byType(KgGlassAction).hitTestable(), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      }
    },
  );
}

double _contrast(Color a, Color b) {
  final lightness = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (lightness.last + .05) / (lightness.first + .05);
}
