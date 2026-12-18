import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';

void main() {
  for (final dpr in [1.0, 2.0, 3.0]) {
    testWidgets('glass moves both edge stripes in its own coordinates @${dpr}x', (
      tester,
    ) async {
      if (const bool.fromEnvironment('UI_REQUIRE_REFRACTION')) {
        expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
      } else if (!ui.ImageFilter.isShaderFilterSupported) {
        return;
      }
      const viewport = Size(320, 420);
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = viewport * dpr;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      final program = (await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
      ))!;
      final shaders = List.generate(4, (_) => program.fragmentShader());
      addTearDown(() {
        for (final shader in shaders) {
          shader.dispose();
        }
      });
      const locations = [
        Rect.fromLTWH(28, 22, 160, 50),
        Rect.fromLTWH(122, 111, 160, 50),
        Rect.fromLTWH(55, 224, 160, 50),
        Rect.fromLTWH(0, 0, 160, 50),
      ];

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: boundary,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xff121212)),
                for (var i = 0; i < locations.length; i++)
                  if (i < 3)
                    Positioned.fromRect(
                      rect: locations[i],
                      child: _sampleTile(shaders[i]),
                    )
                  else
                    const Positioned(
                      left: 82,
                      top: 329,
                      width: 180,
                      height: 60,
                      child: SizedBox(),
                    ),
                // Origin and size inherited through real translated paint and a
                // larger, independently clipped region, not given to the shader.
                Positioned(
                  left: 72,
                  top: 319,
                  width: 180,
                  height: 70,
                  child: ClipRect(
                    child: Transform.translate(
                      offset: const Offset(10, 10),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: 160,
                          height: 50,
                          child: _sampleTile(shaders.last),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final image = (await tester.runAsync(
        () =>
            (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: dpr),
      ))!;
      try {
        final rgba = (await tester.runAsync(() => image.toByteData()))!;
        final sampleRects = [
          ...locations.take(3),
          const Rect.fromLTWH(82, 329, 160, 50),
        ];
        for (final rect in sampleRects) {
          int peak(double start, double end) {
            final x = (rect.center.dx * dpr).round();
            var yPeak = 0;
            var value = -1;
            for (var y = (start * dpr).round(); y < (end * dpr).round(); ++y) {
              final py = (rect.top * dpr).round() + y;
              final red = rgba.getUint8(4 * (py * image.width + x));
              if (red > value) {
                yPeak = y;
                value = red;
              }
            }
            expect(value, greaterThan(100));
            return yPeak;
          }

          final upper = peak(0, 12) / dpr;
          final middle = peak(19, 30) / dpr;
          final lower = peak(37, 50) / dpr;
          expect(upper, lessThanOrEqualTo(3.7), reason: '$rect upper $upper');
          expect(middle, inInclusiveRange(24, 25), reason: '$rect centre');
          expect(lower, greaterThanOrEqualTo(46), reason: '$rect lower $lower');
        }
        const dir = String.fromEnvironment('GLASS_PROOF_DIR');
        if (dir.isNotEmpty) {
          await tester.runAsync(() async {
            final png = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await Directory(dir).create(recursive: true);
            await File(
              '$dir/glass-${dpr.toInt()}x.png',
            ).writeAsBytes(png.buffer.asUint8List());
          });
        }
      } finally {
        image.dispose();
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}

Widget _sampleTile(ui.FragmentShader shader) => Stack(
  fit: StackFit.expand,
  children: [
    const CustomPaint(painter: _Stripes()),
    ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: KgGlassBackdrop(
        shader: shader,
        radius: 21,
        bend: 0.49,
        frost: 0,
        rim: 0,
        strength: 1,
        child: const SizedBox.expand(),
      ),
    ),
  ],
);

class _Stripes extends CustomPainter {
  const _Stripes();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xffffffff);
    for (final y in [5.0, 24.0, 44.0]) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}
