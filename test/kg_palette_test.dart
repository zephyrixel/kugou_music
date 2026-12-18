import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name} playback is neutral and ink is legible', (
      tester,
    ) async {
      final colors = KgColors.forBrightness(brightness);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKgTheme(brightness: brightness),
          home: Builder(
            builder: (context) => FilledButton(
              style: kgPlaybackButtonStyle(context, emphasized: true),
              onPressed: () {},
              child: const Text('播放'),
            ),
          ),
        ),
      );
      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style!;
      final face = style.backgroundColor!.resolve({})!;
      final ink = style.foregroundColor!.resolve({})!;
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
                  for (final role in [
                    KgGlassRole.dock,
                    KgGlassRole.miniPlayer,
                    KgGlassRole.menu,
                  ])
                    KgGlass(
                      role: role,
                      child: TextButton(
                        onPressed: () {},
                        child: Text(role.name),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(KgGlassBackdrop), findsNothing);
        expect(find.byType(TextButton).hitTestable(), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      }
    },
  );
}

double _contrast(Color a, Color b) {
  final lightness = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (lightness.last + .05) / (lightness.first + .05);
}
