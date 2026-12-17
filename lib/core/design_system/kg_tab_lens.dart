import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Paint-only overlay on the dock. It samples the composed tray and its
/// labels; the gesture surface, focus, and semantics remain underneath.
class KgTabLens extends StatefulWidget {
  const KgTabLens({
    super.key,
    required this.lift,
    required this.fill,
    required this.optics,
    required this.labels,
    required this.labelSize,
    required this.labelOrigin,
    required this.accentInk,
    required this.visibility,
  });

  final double lift;
  final Color fill;
  final bool optics;
  final ui.Image? labels;
  final Size labelSize;
  final Offset labelOrigin;
  final ({Color color, Widget child})? accentInk;
  final double visibility;

  @override
  State<KgTabLens> createState() => _KgTabLensState();
}

class _KgTabLensState extends State<KgTabLens> {
  static Future<List<ui.FragmentProgram>?>? _programs;
  ui.FragmentShader? _backdrop;
  ui.FragmentShader? _glyphs;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    _prepareOptics();
  }

  @override
  void didUpdateWidget(KgTabLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.optics != widget.optics) _prepareOptics();
  }

  void _prepareOptics() {
    if (!widget.optics ||
        _requested ||
        !ui.ImageFilter.isShaderFilterSupported) {
      return;
    }
    _requested = true;
    (_programs ??= _load()).then((programs) {
      if (!mounted || programs == null) return;
      setState(() {
        _backdrop = programs[0].fragmentShader();
        _glyphs = programs[1].fragmentShader();
      });
    });
  }

  static Future<List<ui.FragmentProgram>?> _load() async {
    try {
      return await Future.wait([
        ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
        ui.FragmentProgram.fromAsset('shaders/selection_lens.frag'),
      ]);
    } catch (error) {
      debugPrint('KGMusic: tab lens unavailable; using tint ($error)');
      return null;
    }
  }

  @override
  void dispose() {
    _backdrop?.dispose();
    _glyphs?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lift = widget.lift.clamp(0.0, 1.0);
    final backdrop = _backdrop;
    final glyphs = _glyphs;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(999));
    final lowered = widget.fill;
    final tint = lowered.withValues(alpha: lowered.a * (1 - 0.65 * lift));
    final face = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: radius,
        border: lift == 0
            ? null
            : Border.all(
                color: Colors.white.withValues(
                  alpha: (dark ? 0.54 : 0.78) * lift,
                ),
                width: 0.9,
              ),
      ),
      child: const SizedBox.expand(),
    );
    Widget glass = face;
    final labels = widget.labels;
    final ink = widget.accentInk;
    if (widget.optics &&
        backdrop != null &&
        glyphs != null &&
        labels != null &&
        lift > 0.002) {
      // The rim is narrower than the glyph lens: stronger sampling here
      // folds the image back over itself and paints duplicate strokes.
      backdrop
        ..setFloat(2, lift * 0.10)
        ..setFloat(3, 999)
        ..setFloat(4, 0)
        ..setFloat(5, lift * 0.18)
        ..setFloat(6, 1);
      glass = BackdropFilter(
        key: const ValueKey('tab-lens-refraction'),
        filter: ui.ImageFilter.shader(backdrop),
        child: CustomPaint(
          foregroundPainter: _RefractedGlyphs(
            shader: glyphs,
            labels: labels,
            origin: widget.labelOrigin,
            labelSize: widget.labelSize,
            lift: lift,
            accent: ink?.color,
            visibility: widget.visibility,
          ),
          child: face,
        ),
      );
    } else if (ink != null) {
      // Clip the accent copy to this exact lens, including half-covered
      // glyphs. All hit testing, keyboard focus, and semantics stay in the
      // interactive row below. Keep this path usable without GPU filters.
      glass = Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          face,
          Positioned.fromRect(
            rect: -widget.labelOrigin & widget.labelSize,
            child: ExcludeFocus(
              child: ExcludeSemantics(
                child: Opacity(opacity: widget.visibility, child: ink.child),
              ),
            ),
          ),
        ],
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: lift == 0
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.23 * lift),
                  blurRadius: 8 * lift,
                  offset: Offset(0, 2 * lift),
                ),
              ],
      ),
      child: ClipRRect(borderRadius: radius, child: glass),
    );
  }
}

class _RefractedGlyphs extends CustomPainter {
  const _RefractedGlyphs({
    required this.shader,
    required this.labels,
    required this.origin,
    required this.labelSize,
    required this.lift,
    required this.accent,
    required this.visibility,
  });

  final ui.FragmentShader shader;
  final ui.Image labels;
  final Offset origin;
  final Size labelSize;
  final double lift;
  final Color? accent;
  final double visibility;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, lift)
      ..setFloat(3, origin.dx)
      ..setFloat(4, origin.dy)
      ..setFloat(5, labelSize.width)
      ..setFloat(6, labelSize.height)
      ..setFloat(7, accent?.r ?? 0)
      ..setFloat(8, accent?.g ?? 0)
      ..setFloat(9, accent?.b ?? 0)
      ..setFloat(10, accent?.a ?? 0)
      ..setFloat(11, visibility)
      ..setImageSampler(0, labels);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_RefractedGlyphs oldDelegate) =>
      labels != oldDelegate.labels ||
      origin != oldDelegate.origin ||
      labelSize != oldDelegate.labelSize ||
      lift != oldDelegate.lift ||
      accent != oldDelegate.accent ||
      visibility != oldDelegate.visibility;
}
