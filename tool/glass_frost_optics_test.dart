import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';

const _viewport = Size(390, 280);
const _glass = Rect.fromLTWH(20, 130, 350, 61);

void main() {
  for (final dpr in [1.0, 2.0, 3.0]) {
    testWidgets(
      'glass frost keeps one peak and preserves edge refraction @${dpr}x',
      (tester) async {
        expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
        tester.view.devicePixelRatio = dpr;
        tester.view.physicalSize = _viewport * dpr;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final shader = (await tester.runAsync(
          () => ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
        ))!.fragmentShader();
        addTearDown(shader.dispose);
        final boundary = GlobalKey();
        for (final role in [
          KgGlassRole.dock,
          KgGlassRole.miniPlayer,
          KgGlassRole.menu,
        ]) {
          for (final dark in [false, true]) {
            await tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: RepaintBoundary(
                  key: boundary,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _FrostLines(dark)),
                      Positioned.fromRect(
                        rect: _glass,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: KgGlassBackdrop(
                            shader: shader,
                            radius: 999,
                            bend: role.bend,
                            frost: role.frostSigma > 0
                                ? ui.ImageFilter.blur(
                                    sigmaX: role.frostSigma,
                                    sigmaY: role.frostSigma,
                                  )
                                : null,
                            bodyFrostRadius: role.bodyFrostRadius,
                            rim: role.rim,
                            strength: 1,
                            child: const SizedBox.expand(),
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
              final bg = dark ? 23 : 238;
              int contrast(int x, int y) =>
                  (rgba.getUint8((y * image.width + x) * 4) - bg).abs();
              final y = (154 * dpr).round();
              final start = (179 * dpr).round();
              final stroke = List.generate(
                (17 * dpr).round(),
                (i) => contrast(start + i, y),
              );
              final peak = stroke.reduce(math.max);
              final center = stroke.indexOf(peak);
              final reason = '${role.name} dark=$dark @${dpr}x: $stroke';
              expect(peak, greaterThan(40), reason: reason);
              expect(
                (start + center) / dpr,
                inInclusiveRange(187, 188),
                reason: reason,
              );
              // Check outside the original line, not at a variable offset
              // from the first pixel of a multi-pixel peak.
              final rawLeft = (187 * dpr).round() - start;
              final rawEnd = (188 * dpr).round() - start;
              expect(stroke[rawLeft - 1], greaterThan(15), reason: reason);
              expect(stroke[rawEnd], greaterThan(15), reason: reason);
              if (role.bodyFrostRadius != null) {
                expect(peak, inInclusiveRange(115, 175), reason: reason);
              }
              for (final side in [-1, 1]) {
                for (
                  var at = center + side;
                  at >= 0 && at < stroke.length;
                  at += side
                ) {
                  expect(
                    stroke[at],
                    lessThanOrEqualTo(stroke[at - side] + 1),
                    reason: reason,
                  );
                }
              }

              final edgeX = (75 * dpr).round();
              final top = (128 * dpr).round();
              final edge = List.generate(
                (14 * dpr).round(),
                (i) => contrast(edgeX, top + i),
              );
              final edgePeak = edge.reduce(math.max);
              expect(edgePeak, greaterThan(35), reason: '$reason edge=$edge');
              if (role.bodyFrostRadius != null) {
                expect(
                  edgePeak,
                  greaterThan(125),
                  reason: '$reason edge=$edge',
                );
                if (dark) {
                  // Measure a neutral dark section separate from the line:
                  // directional lighting is assembled after reconstruction.
                  final x = (169 * dpr).round();
                  final y = (130 * dpr).round();
                  final rim = List.generate(
                    (6 * dpr).round(),
                    (i) => contrast(x, y + i),
                  );
                  expect(rim.reduce(math.max), inInclusiveRange(43, 46));
                  expect(
                    rim.where((sample) => sample >= 4).length,
                    (3 * dpr).round(),
                  );
                }
              }
              // The untranslated line is at y=133. A Gaussian performed
              // before the shader can lose this geometric shift entirely.
              expect(
                (top + edge.indexOf(edgePeak)) / dpr,
                inInclusiveRange(129, 131.6),
                reason: '$reason edge=$edge',
              );
            } finally {
              image.dispose();
            }
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

class _FrostLines extends CustomPainter {
  const _FrostLines(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    const light = Color(0xffeeeeee);
    const darkInk = Color(0xff171719);
    canvas.drawColor(dark ? darkInk : light, BlendMode.src);
    final stroke = Paint()..color = dark ? light : darkInk;
    canvas.drawRect(const Rect.fromLTWH(187, 60, 1, 147), stroke);
    canvas.drawRect(const Rect.fromLTWH(45, 133, 85, 1), stroke);
  }

  @override
  bool shouldRepaint(_FrostLines oldDelegate) => oldDelegate.dark != dark;
}
