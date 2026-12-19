import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';

const _requireRefraction = bool.fromEnvironment('UI_REQUIRE_REFRACTION');

void main() {
  testWidgets('lens bends glyphs without old white ink', (tester) async {
    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    await tester.runAsync(
      () => Future.wait([
        ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
        ui.FragmentProgram.fromAsset('shaders/selection_lens.frag'),
      ]),
    );
    final canvas = GlobalKey();
    const accent = Color(0xFF238AFF);
    Widget sample(Color ink) => Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: Text(
            'M M',
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 22, color: ink),
          ),
        ),
        // A fine stencil crosses the optical band at the right cap. The
        // central text guards against repainting white ink or magnifying it.
        Positioned(
          left: 196,
          width: 2,
          top: 28,
          height: 20,
          child: ColoredBox(color: ink),
        ),
      ],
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
    final inside = RRect.fromRectAndRadius(
      geometry.shift(-rect.topLeft).deflate(2),
      const Radius.circular(999),
    );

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
            for (var x = inside.left.floor(); x < inside.right.ceil(); x++) {
              if (!inside.contains(Offset(x + 0.5, y + 0.5))) continue;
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
    await tester.runAsync(() async {
      enabled.value = true;
      // The production lens queues its glyph capture after this frame. Start
      // both captures in the real async zone and fence that raster work with
      // a second capture of this same surface, rather than sleeping.
      await tester.pump();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(canvas),
      );
      final fence = await boundary.toImage();
      fence.dispose();
    });
    await tester.pump();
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
  }, skip: !_requireRefraction);
}
