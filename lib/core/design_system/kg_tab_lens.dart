import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';

const kgTabCapsuleRadius = Radius.circular(999);

/// Paint-only lens over label-free chrome. Label ink is sampled separately
/// inside this shape; the neutral labels are clipped out of it by the tray.
class KgTabLens extends StatefulWidget {
  const KgTabLens({
    super.key,
    required this.lift,
    required this.fill,
    required this.optics,
    required this.solid,
    required this.labels,
    required this.labelSize,
    required this.labelOrigin,
    required this.accentInk,
    required this.visibility,
  });

  final double lift;
  final Color fill;
  final bool optics;
  final bool solid;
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
    const radius = BorderRadius.all(kgTabCapsuleRadius);
    final tint = widget.fill.withValues(
      alpha:
          widget.fill.a *
          widget.visibility *
          (widget.solid ? 1 : 1 - 0.65 * lift),
    );
    final face = ColoredBox(color: tint);
    Widget glass = face;
    final labels = widget.labels;
    final ink = widget.accentInk;
    if (widget.optics &&
        backdrop != null &&
        glyphs != null &&
        labels != null &&
        lift > 0.002) {
      // Sample no labels in this pass. A directional rim reacts to the tray
      // and background instead of drawing a uniform white outline.
      glass = KgGlassBackdrop(
        key: const ValueKey('tab-lens-refraction'),
        shader: backdrop,
        bend: 0,
        capsuleLift: lift,
        bodyFrostRadius: 0,
        radius: kgTabCapsuleRadius.x,
        rim: lift * 0.34,
        strength: lift * widget.visibility,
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
    // Transparent glass must not pick up its own contact shadow. Paint the
    // outer-only blur after refraction; keep the solid accessibility surface
    // and its original elevation unchanged.
    final outerShadow =
        widget.optics &&
        !widget.solid &&
        ui.ImageFilter.isShaderFilterSupported;
    return DecoratedBox(
      position: outerShadow
          ? DecorationPosition.foreground
          : DecorationPosition.background,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: lift == 0
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (outerShadow ? 0.15 : 0.23) * lift,
                  ),
                  blurRadius: 8 * lift,
                  offset: outerShadow ? Offset.zero : Offset(0, 2 * lift),
                  blurStyle: outerShadow ? BlurStyle.outer : BlurStyle.normal,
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
      ..setFloat(12, labels.width.toDouble())
      ..setFloat(13, labels.height.toDouble())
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

/// Unlike ClipPath, this paint clip does not make the selected label's
/// accessibility/focus/hover target disappear inside the lens.
class KgOutsideTabLens extends SingleChildRenderObjectWidget {
  const KgOutsideTabLens({super.key, required this.lens, required super.child});

  final RRect lens;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOutsideLens(lens);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderOutsideLens).lens = lens;
  }
}

class _RenderOutsideLens extends RenderProxyBox {
  _RenderOutsideLens(this._lens);

  RRect _lens;
  set lens(RRect value) {
    if (_lens == value) return;
    _lens = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(_lens);
    // The outside rectangle must contain the whole lens, including the
    // lifted edge that extends a few logical pixels beyond the tray.
    path.addRect((Offset.zero & size).expandToInclude(_lens.outerRect));
    layer = context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      path,
      super.paint,
      oldLayer: layer as ClipPathLayer?,
    );
  }
}
