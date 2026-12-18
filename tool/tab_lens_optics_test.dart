import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';

void main() {
  testWidgets('lens bends glyphs without old white ink', (tester) async {
    if (!const bool.fromEnvironment('UI_REQUIRE_REFRACTION')) return;
    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    await tester.runAsync(() async {
      await ui.FragmentProgram.fromAsset('shaders/selection_lens.frag');
    });
    final canvas = GlobalKey();
    const accent = Color(0xFF238AFF);
    Widget sample(Color ink) => Center(
      child: Text(
        'M M',
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 22, color: ink),
      ),
    );
    final enabled = ValueNotifier<bool>(false);
    addTearDown(enabled.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: canvas,
            child: SizedBox(
              width: 288,
              height: 76,
              child: ValueListenableBuilder<bool>(
                valueListenable: enabled,
                builder: (context, optics, child) => KgLiquidSelection(
                  selectedIndex: 1,
                  count: 3,
                  optics: optics,
                  labels: sample(Colors.white),
                  accentInk: (color: accent, child: sample(accent)),
                  fill: Colors.transparent,
                  onSelected: (_) {},
                  child: child!,
                ),
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        ),
      ),
    );
    final lens = find.byKey(const ValueKey('tab-lens-face'));
    final filter = find.byKey(const ValueKey('tab-lens-refraction'));
    final pointer = await tester.startGesture(tester.getCenter(lens));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final geometry = tester.getRect(lens);
    final rect = tester.getRect(find.byKey(canvas));

    Future<({Set<int> blue, Set<int> white})> ink() async {
      final render = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(canvas),
      );
      return (await tester.runAsync(() async {
        final im = render.toImageSync();
        try {
          final pixels = (await im.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final white = <int>{};
          final blue = <int>{};
          for (var y = 22; y < 53; y++) {
            for (var x = 96; x < 192; x++) {
              final at = y * im.width + x;
              final r = pixels.getUint8(at * 4);
              final g = pixels.getUint8(at * 4 + 1);
              final b = pixels.getUint8(at * 4 + 2);
              if (r > 158 && (r - g).abs() < 16 && (r - b).abs() < 16) {
                white.add(at);
              }
              if (b > 110 && b - r > 70) blue.add(at);
            }
          }
          return (blue: blue, white: white);
        } finally {
          im.dispose();
        }
      }))!;
    }

    final plain = await ink();
    expect(plain.blue, isNotEmpty);
    expect(plain.white, isEmpty);
    expect(filter, findsNothing);
    enabled.value = true;
    for (var attempt = 0; attempt < 30; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
      if (filter.evaluate().isNotEmpty) break;
    }
    expect(filter, findsOneWidget);
    expect(tester.getRect(lens), geometry);
    expect(tester.getRect(find.byKey(canvas)), rect);
    final refracted = await ink();
    expect(refracted.blue.difference(plain.blue).length, greaterThan(12));
    expect(plain.blue.difference(refracted.blue), isNotEmpty);
    // White original ink must not be in either paint pass inside the lens.
    expect(refracted.white, isEmpty);
    await pointer.cancel();
    await tester.pumpAndSettle();
    expect(filter, findsNothing);
  });
}
