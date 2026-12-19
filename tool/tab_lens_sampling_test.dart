import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_tab_lens.dart';

const _size = Size(290, 120);
const _lensSize = Size(80, 54);
const _accent = Color(0xff4cadff);
const _rimTop = 38.23;
const _left = 111.1;
const _rulers = [
  (center: Offset(117.1, 65.23), normal: Offset(-1, 0)),
  (center: Offset(185.1, 65.23), normal: Offset(1, 0)),
  (center: Offset(151.1, 44.23), normal: Offset(0, -1)),
  (center: Offset(151.1, 86.23), normal: Offset(0, 1)),
  (center: Offset(123.251, 50.381), normal: Offset(-0.7071, -0.7071)),
];

void main() {
  testWidgets('capsule optics stay continuous at fractional pixel positions', (
    tester,
  ) async {
    final previousShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = previousShadows);
    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final key = GlobalKey();
    final textures = (await tester.runAsync(() async {
      await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
      await ui.FragmentProgram.fromAsset('shaders/selection_lens.frag');
      return (
        labels: await _labels(hasInk: true),
        empty: await _labels(hasInk: false),
        rulers: await _labels(hasInk: false, rulers: true),
      );
    }))!;
    addTearDown(textures.labels.dispose);
    addTearDown(textures.empty.dispose);
    addTearDown(textures.rulers.dispose);

    for (final dpr in [1, 2, 3]) {
      tester.view.devicePixelRatio = dpr.toDouble();
      tester.view.physicalSize = _size * dpr.toDouble();

      Future<Uint8List> frame(
        double left,
        _BackdropKind scene, {
        bool rulerInk = false,
      }) async {
        await tester.runAsync(() async {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: RepaintBoundary(
                key: key,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _Backdrop(scene)),
                    Positioned(
                      left: left,
                      top: _rimTop,
                      width: _lensSize.width,
                      height: _lensSize.height,
                      child: KgTabLens(
                        lift: 1,
                        fill:
                            scene == _BackdropKind.neutral ||
                                scene == _BackdropKind.colored
                            ? const Color(0x12000000)
                            : const Color(0xff30343d),
                        optics: true,
                        solid: false,
                        labels: rulerInk
                            ? textures.rulers
                            : scene == _BackdropKind.flat
                            ? textures.labels
                            : textures.empty,
                        labelSize: const Size(290, 64),
                        labelOrigin: Offset(left, _rimTop - 35),
                        accentInk: (color: _accent, child: const SizedBox()),
                        visibility: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(key),
          );
          final fence = await boundary.toImage();
          fence.dispose();
        });
        await tester.pump();
        expect(
          find.byKey(const ValueKey('tab-lens-refraction')),
          findsOneWidget,
        );
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        return (await tester.runAsync(() async {
          final frame = await boundary.toImage(pixelRatio: dpr.toDouble());
          try {
            return (await frame.toByteData())!.buffer.asUint8List();
          } finally {
            frame.dispose();
          }
        }))!;
      }

      int pixel(int x, int y) => (y * 290 * dpr + x) * 4;
      for (final scene in [_BackdropKind.flat, _BackdropKind.pattern]) {
        final flat = scene == _BackdropKind.flat;
        Uint8List? previous;
        var peak = 0;
        var ink = 0;
        var whiteLeak = false;
        // Forward, then reverse over the same fractions. Avoid counting the
        // moving silhouette's antialiasing as noise inside the edge.
        for (final f in [0, 1, 2, 3, 4, 3, 2, 1, 0]) {
          final start = 111.10 + 0.125 * f;
          final current = await frame(start, scene);
          for (var y = 48 * dpr; y < 80 * dpr; y++) {
            for (var x = 130 * dpr; x < 190 * dpr; x++) {
              final dx = (x + 0.5) / dpr - (start + 40);
              final dy = ((y + 0.5) / dpr - (_rimTop + 27)).abs();
              final cap = math.max(dx.abs() - 13, 0.0);
              final inset = 27 - math.sqrt(cap * cap + dy * dy);
              if (inset < 1.75 || (!flat && (dx < 18 || inset > 7))) continue;
              final i = pixel(x, y);
              int signal(Uint8List frame) =>
                  flat ? frame[i + 2] - frame[i] : frame[i];
              final value = signal(current);
              if (flat) {
                ink = math.max(ink, value);
                whiteLeak |= current[i] > 158 && value.abs() < 16;
              }
              if (previous case final old?) {
                peak = math.max(peak, (value - signal(old)).abs());
              }
            }
          }
          previous = current;
        }
        expect(
          peak,
          lessThanOrEqualTo(flat ? 16 : 58),
          reason: '${dpr}x $scene',
        );
        if (flat) {
          expect(ink, greaterThan(155));
          expect(whiteLeak, isFalse);
          final rest = previous!;
          final rim = rest[pixel(153 * dpr, 40 * dpr)];
          final body = rest[pixel(153 * dpr, 47 * dpr)];
          expect(rim - body, greaterThan(8), reason: '${dpr}x rim lost');
        }
      }

      // The tray changes while the same elevated lens stays over it. A
      // contact shadow belongs outside the lens, never in this readback.
      final neutral = await frame(111.1, _BackdropKind.neutral);
      final colored = await frame(111.1, _BackdropKind.colored);
      final center = pixel(151 * dpr, 64 * dpr);
      expect(
        neutral[center],
        inInclusiveRange(227, 235),
        reason: '${dpr}x center was darkened',
      );
      expect(
        colored[center + 1] - colored[center],
        greaterThan(135),
        reason: '${dpr}x moving background color was dampened',
      );

      final edge = await frame(111.1, _BackdropKind.stripe);
      final red = [
        for (var y = 39 * dpr; y < 46 * dpr; y++) edge[pixel(153 * dpr, y)],
      ];
      final crest = red.reduce(math.max);
      expect(crest, greaterThan(105));
      expect(39 + red.indexOf(crest) / dpr, inInclusiveRange(39.0, 42.0));

      // The same physical marks in different textures should travel together,
      // including around the corner. Subtract the material so its rim does
      // not shift the measured stroke centroid.
      final glass = await frame(_left, _BackdropKind.rulers);
      final ink = await frame(_left, _BackdropKind.plain, rulerInk: true);
      final blank = await frame(_left, _BackdropKind.plain);
      for (final (:center, :normal) in _rulers) {
        double shift(Uint8List pixels, int channel) {
          var total = 0.0;
          var moment = 0.0;
          for (
            var y = (center.dy - 6).floor() * dpr;
            y < (center.dy + 6).ceil() * dpr;
            y++
          ) {
            for (
              var x = (center.dx - 6).floor() * dpr;
              x < (center.dx + 6).ceil() * dpr;
              x++
            ) {
              final delta = Offset((x + .5) / dpr, (y + .5) / dpr) - center;
              final outward = delta.dx * normal.dx + delta.dy * normal.dy;
              final tangent = delta.dx * normal.dy - delta.dy * normal.dx;
              if (outward < -3 || outward > 4.8 || tangent.abs() > 2) continue;
              final i = pixel(x, y) + channel;
              final signal = math.max(0, pixels[i] - blank[i]);
              total += signal;
              moment += signal * outward;
            }
          }
          expect(total, greaterThan(100 * dpr), reason: '${dpr}x $center');
          return moment / total;
        }

        final backdropShift = shift(glass, 0);
        final inkShift = shift(ink, 2);
        expect(backdropShift, greaterThan(1.0), reason: '${dpr}x $center');
        expect(
          inkShift,
          closeTo(backdropShift, 0.65),
          reason: '${dpr}x $center',
        );
      }
    }
  }, skip: !const bool.fromEnvironment('UI_REQUIRE_REFRACTION'));
}

Future<ui.Image> _labels({required bool hasInk, bool rulers = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(2);
  if (hasInk) {
    final painter = TextPainter(
      text: const TextSpan(
        text: 'M M',
        style: TextStyle(fontSize: 23, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, const Offset(123, 16));
    painter.dispose();
    canvas.drawLine(
      const Offset(147, 40),
      const Offset(185, 55),
      Paint()..color = Colors.white,
    );
  }
  if (rulers) {
    canvas.translate(0, -35);
    _drawRulers(canvas);
  }
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(580, 128);
  } finally {
    picture.dispose();
  }
}

void _drawRulers(Canvas canvas) {
  final paint = Paint()
    ..color = Colors.white
    ..strokeWidth = 2.5;
  for (final (:center, :normal) in _rulers) {
    final tangent = Offset(-normal.dy, normal.dx) * 5;
    canvas.drawLine(center - tangent, center + tangent, paint);
  }
}

enum _BackdropKind { flat, pattern, stripe, neutral, colored, rulers, plain }

class _Backdrop extends CustomPainter {
  const _Backdrop(this.kind);
  final _BackdropKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(switch (kind) {
      _BackdropKind.neutral => const Color(0xffebebeb),
      _BackdropKind.colored => const Color(0xff2bc181),
      _ => const Color(0xff384048),
    }, BlendMode.src);
    final highlight = Paint()..color = const Color(0xffdde3e4);
    if (kind == _BackdropKind.rulers) {
      _drawRulers(canvas);
    } else if (kind == _BackdropKind.stripe) {
      canvas.drawRect(const Rect.fromLTWH(128, 43, 46, 1), highlight);
    } else if (kind == _BackdropKind.pattern) {
      canvas.drawPath(
        Path()
          ..moveTo(96, 10)
          ..lineTo(154, 10)
          ..lineTo(223, 120)
          ..lineTo(164, 120)
          ..close(),
        highlight,
      );
      final lines = Paint()..color = const Color(0xff121b26);
      for (var i = 0; i < 5; i++) {
        canvas.drawLine(
          Offset(111 + i * 11, 10),
          Offset(174 + i * 11, 120),
          lines,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Backdrop oldDelegate) => oldDelegate.kind != kind;
}
