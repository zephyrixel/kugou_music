import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';

void main() {
  testWidgets('raised lens displaces already-drawn label pixels', (
    tester,
  ) async {
    if (!const bool.fromEnvironment('UI_REQUIRE_REFRACTION')) return;
    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    await tester.runAsync(() async {
      await ui.FragmentProgram.fromAsset('shaders/selection_lens.frag');
    });
    final canvas = GlobalKey();
    final labels = GlobalKey();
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
                  opticalSource: labels,
                  fill: Colors.transparent,
                  onSelected: (_) {},
                  child: child!,
                ),
                child: ColoredBox(
                  color: Colors.black,
                  child: RepaintBoundary(
                    key: labels,
                    child: const Center(
                      child: Text(
                        'M M',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 22, color: Colors.white),
                      ),
                    ),
                  ),
                ),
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

    Future<Set<int>> brightInk() async {
      final render = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(canvas),
      );
      return (await tester.runAsync(() async {
        final im = render.toImageSync();
        try {
          final pixels = (await im.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return {
            for (var y = 22; y < 53; y++)
              for (var x = 96; x < 192; x++)
                if (pixels.getUint8((y * im.width + x) * 4) > 170)
                  y * im.width + x,
          };
        } finally {
          im.dispose();
        }
      }))!;
    }

    final plain = await brightInk();
    expect(plain, isNotEmpty);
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
    final refracted = await brightInk();
    // Same geometry, colors, and threshold. At the raised lens boundary
    // the displaced glyph extends into previously dark pixels, not just
    // brighter pixels at its original location.
    expect(refracted.difference(plain).length, greaterThan(12));
    expect(plain.difference(refracted), isNotEmpty);
    await pointer.cancel();
    await tester.pumpAndSettle();
    expect(filter, findsNothing);
  });
}
