import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'settings apply native glass quality only on a capable renderer',
    (tester) async {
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
      harness.router.go('/account/settings');
      await tester.pumpAndSettle();

      final scaffold = find
          .ancestor(of: find.text('降低透明度'), matching: find.byType(Scaffold))
          .first;
      GlassQuality? qualityAt(Finder where) {
        final context = tester.element(where);
        return GlassThemeData.of(context).qualityFor(context);
      }

      final picker = find.byTooltip('选择玻璃效果');
      expect(qualityAt(scaffold), isNull);
      if (!KgGlassSettings.supportsQualitySelection) {
        expect(picker, findsNothing);
        await harness.settings.setGlassRendering(GlassRendering.premium);
        await tester.pumpAndSettle();
        expect(qualityAt(scaffold), isNull);
        return;
      }

      Future<void> choose(String label) async {
        await tester.ensureVisible(picker);
        await tester.tap(picker);
        await tester.pumpAndSettle();
        final menuItems = find.byType(GlassMenuItem);
        expect(
          tester.widgetList<GlassMenuItem>(menuItems).map((item) => item.title),
          ['自动', '标准', '高质量'],
        );
        await tester.tap(
          find.descendant(of: menuItems, matching: find.text(label)),
        );
        await tester.pumpAndSettle();
      }

      await choose('标准');
      expect(harness.settings.settings.glassRendering, GlassRendering.standard);
      expect(qualityAt(scaffold), GlassQuality.standard);

      Future<void> verifyDock(GlassQuality quality) async {
        harness.router.go(MusicDestination.home.path);
        await tester.pumpAndSettle();
        final dock = find.byType(GlassTabBar).first;
        expect(qualityAt(dock), quality);
        expect(
          find.descendant(of: dock, matching: find.byType(LiquidGlassLayer)),
          quality == GlassQuality.premium ? findsWidgets : findsNothing,
        );
        harness.router.go('/account/settings');
        await tester.pumpAndSettle();
      }

      await verifyDock(GlassQuality.standard);
      await choose('高质量');
      expect(qualityAt(scaffold), GlassQuality.premium);
      await verifyDock(GlassQuality.premium);

      await tester.tap(find.text('降低透明度'));
      await tester.pumpAndSettle();
      expect(qualityAt(scaffold), isNull);
      expect(KgGlassSettings.solidOf(tester.element(scaffold)), isTrue);
      expect(harness.settings.settings.glassRendering, GlassRendering.premium);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      expect(find.byType(GlassMenuItem), findsNothing);

      await tester.tap(find.text('降低透明度'));
      await tester.pumpAndSettle();
      expect(qualityAt(scaffold), GlassQuality.premium);
      await choose('自动');
      expect(qualityAt(scaffold), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
