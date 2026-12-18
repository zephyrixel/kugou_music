import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Paints the progress, buffered and unbuffered portions as a single stroke.
/// The lens only bends that known geometry; it never samples the scene.
class SeekLensTrack extends SliderTrackShape with BaseSliderTrackShape {
  const SeekLensTrack({required this.lift});

  final double lift;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (track.isEmpty) return;
    final radius = (track.height / 2).clamp(0.0, track.width / 2);
    final progress = ((thumbCenter.dx - track.left) / track.width).clamp(
      0.0,
      1.0,
    );
    final secondary =
        (((secondaryOffset?.dx ?? thumbCenter.dx) - track.left) / track.width)
            .clamp(0.0, 1.0);
    final ltr = textDirection == TextDirection.ltr;
    final buffered = ltr
        ? secondary.clamp(progress, 1.0)
        : secondary.clamp(0.0, progress);
    Color lerp(Color? inactive, Color? active) =>
        Color.lerp(inactive, active, enableAnimation.value) ??
        Colors.transparent;
    final played = lerp(
      sliderTheme.disabledActiveTrackColor,
      sliderTheme.activeTrackColor,
    );
    final remainder = lerp(
      sliderTheme.disabledInactiveTrackColor,
      sliderTheme.inactiveTrackColor,
    );
    final queued = Color.alphaBlend(
      lerp(
        sliderTheme.disabledSecondaryActiveTrackColor,
        sliderTheme.secondaryActiveTrackColor,
      ),
      remainder,
    );
    final y = track.center.dy;
    final left = track.left + radius;
    final right = track.right - radius;
    final path = Path()..moveTo(left, y);
    final canvas = context.canvas;
    RRect? gel;
    if (lift > .001) {
      final width = (5 + 23 * lift).clamp(0.0, track.width);
      final height = 5 + 11 * lift;
      final x = thumbCenter.dx.clamp(
        track.left + width / 2,
        track.right - width / 2,
      );
      final rect = Rect.fromCenter(
        center: Offset(x, y),
        width: width,
        height: height,
      );
      gel = RRect.fromRectAndRadius(rect, Radius.circular(height / 2));
      final entry = rect.left.clamp(left, right);
      final exit = rect.right.clamp(left, right);
      final mid = x.clamp(entry, exit);
      final peak = y - 2.4 * lift;
      final a = (mid - entry) * .55;
      final b = (exit - mid) * .55;
      path
        ..lineTo(entry, y)
        ..cubicTo(entry + a, y, mid - a, peak, mid, peak)
        ..cubicTo(mid + b, peak, exit - b, y, exit, y);
      canvas.drawRRect(
        gel,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
            played.withValues(alpha: .22 * lift),
            played.withValues(alpha: .07 * lift),
          ]),
      );
    }
    path.lineTo(right, y);
    final fill = ui.Gradient.linear(
      track.centerLeft,
      track.centerRight,
      ltr
          ? [played, played, queued, queued, remainder, remainder]
          : [remainder, remainder, queued, queued, played, played],
      ltr
          ? [0, progress, progress, buffered, buffered, 1]
          : [0, buffered, buffered, progress, progress, 1],
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = radius * 2
        ..shader = fill,
    );
    if (gel != null) {
      final rect = gel.outerRect;
      canvas.drawRRect(
        gel.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
            played.withValues(alpha: .74 * lift),
            played.withValues(alpha: .22 * lift),
          ]),
      );
    }
  }
}
