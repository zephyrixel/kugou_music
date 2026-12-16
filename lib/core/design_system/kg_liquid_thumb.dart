import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// The quiet track grows a translucent lens while the user scrubs. Use
/// Slider's own activation signal so the value and touch target stay native.
class KgLiquidThumb extends SliderComponentShape {
  const KgLiquidThumb({this.reduced = false});
  final bool reduced;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(4, 4);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final active = reduced
        ? 0.0
        : const ElasticOutCurve(
            0.73,
          ).transform(activationAnimation.value).clamp(0.0, 1.13);
    final tint =
        Color.lerp(
          sliderTheme.disabledThumbColor,
          sliderTheme.thumbColor,
          enableAnimation.value,
        ) ??
        Colors.white;
    if (active < 0.006) {
      context.canvas.drawCircle(center, 1.8, Paint()..color = tint);
      return;
    }
    final rect = Rect.fromCenter(
      center: center,
      width: 4 + 24 * active,
      height: 4 + 11 * active,
    );
    final gel = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height * 0.5),
    );
    final sheen = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
      tint.withValues(alpha: 0.93),
      tint.withValues(alpha: 0.37),
    ]);
    context.canvas.drawShadow(
      Path()..addRRect(gel),
      Colors.black,
      active * 2,
      true,
    );
    context.canvas.drawRRect(gel, Paint()..shader = sheen);
    context.canvas.drawRRect(
      gel.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = tint.withValues(alpha: 0.85),
    );
  }
}
