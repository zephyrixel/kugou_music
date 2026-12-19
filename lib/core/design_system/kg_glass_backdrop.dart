import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A paint-only filter for chrome. The renderer supplies the input texture
/// extent; the actual shape and the view-to-surface affine come from layout.
class KgGlassBackdrop extends SingleChildRenderObjectWidget {
  const KgGlassBackdrop({
    super.key,
    required this.shader,
    this.fallback,
    required this.radius,
    required this.bend,
    this.frost,
    this.bodyFrostRadius,
    this.capsuleLift = 0,
    required this.rim,
    required this.strength,
    required super.child,
  });

  final ui.FragmentShader? shader;
  final ui.ImageFilter? fallback;
  final double radius;
  final double bend;
  final ui.ImageFilter? frost;

  /// Null uses the renderer's sampling. Zero reconstructs fractional texels
  /// without frost; a positive radius softly integrates the interior.
  final double? bodyFrostRadius;
  final double capsuleLift;
  final double rim;
  final double strength;

  _GlassUniforms _uniforms(BuildContext context) {
    final view = View.of(context);
    return (
      shader: shader,
      fallback: fallback,
      view: view,
      radius: radius,
      bend: bend,
      frost: frost,
      bodyFrostRadius: bodyFrostRadius,
      capsuleLift: capsuleLift,
      rim: rim,
      strength: strength,
    );
  }

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassBackdrop(_uniforms(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGlassBackdrop).uniforms = _uniforms(context);
  }
}

typedef _GlassUniforms = ({
  ui.FragmentShader? shader,
  ui.ImageFilter? fallback,
  ui.FlutterView view,
  double radius,
  double bend,
  ui.ImageFilter? frost,
  double? bodyFrostRadius,
  double capsuleLift,
  double rim,
  double strength,
});

class _RenderGlassBackdrop extends RenderProxyBox {
  _RenderGlassBackdrop(this._uniforms);

  _GlassUniforms _uniforms;

  set uniforms(_GlassUniforms value) {
    if (value == _uniforms) return;
    _uniforms = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  BackdropFilterLayer? get layer => super.layer as BackdropFilterLayer?;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty) {
      layer = null;
      return;
    }
    final u = _uniforms;
    if (u.strength <= 0 || (u.shader == null && u.fallback == null)) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final backdrop = layer ?? BackdropFilterLayer();
    backdrop.filter = u.shader == null ? u.fallback : _shaderFilter(u);
    layer = backdrop;
    context.pushLayer(
      backdrop,
      super.paint,
      offset,
      childPaintBounds: offset & size,
    );
  }

  ui.ImageFilter _shaderFilter(_GlassUniforms u) {
    final geometry = getTransformTo(null);
    final matrix = geometry.storage;
    final affine = matrix[3] == 0 && matrix[7] == 0 && matrix[15] == 1;
    final inverse = affine ? Matrix4.tryInvert(geometry) : null;
    final local = inverse?.storage;
    final ratio = u.view.devicePixelRatio;
    final viewSize = u.view.physicalSize;
    final valid =
        local != null &&
        matrix[12].isFinite &&
        matrix[13].isFinite &&
        local.every((value) => value.isFinite);
    final out = u.shader!;
    // The first vec2 and sampler are owned by the engine. Only enable the
    // view-pixel projection if the input extent agrees (checked in GLSL).
    out
      ..setFloat(2, valid ? viewSize.width : -1)
      ..setFloat(3, valid ? viewSize.height : -1)
      ..setFloat(4, size.width)
      ..setFloat(5, size.height)
      ..setFloat(6, (local?[0] ?? 1) / ratio)
      ..setFloat(7, (local?[4] ?? 0) / ratio)
      ..setFloat(8, (local?[1] ?? 0) / ratio)
      ..setFloat(9, (local?[5] ?? 1) / ratio)
      ..setFloat(10, local?[12] ?? 0)
      ..setFloat(11, local?[13] ?? 0)
      ..setFloat(12, matrix[0] * ratio)
      ..setFloat(13, matrix[4] * ratio)
      ..setFloat(14, matrix[1] * ratio)
      ..setFloat(15, matrix[5] * ratio)
      ..setFloat(16, u.radius)
      ..setFloat(17, u.bend)
      ..setFloat(18, u.rim)
      ..setFloat(19, u.strength)
      ..setFloat(20, u.bodyFrostRadius ?? -1)
      ..setFloat(21, u.capsuleLift);
    final lens = ui.ImageFilter.shader(out);
    final frost = u.frost;
    // Refract the original viewport first. A pre-blurred input has different
    // bounds and would switch off the local geometry projection. Applying the
    // engine's Gaussian afterward gives one smooth stroke instead of offset
    // copies. The dock uses a locally reconstructed body instead, so the
    // filter leaves its shader-generated highlight sharp.
    return frost == null
        ? lens
        : ui.ImageFilter.compose(outer: frost, inner: lens);
  }
}
