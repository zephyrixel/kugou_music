import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';

/// Independently clipped material for floating chrome, never a scrolling cell.
///
/// Impeller can sample behind the glass in one filter pass. The blur fallback
/// keeps the same shape, contrast and child semantics on other backends.
class KgGlass extends StatefulWidget {
  const KgGlass({
    super.key,
    required this.child,
    this.radius = 999,
    this.clear = false,
    this.interactive = false,
  });

  final Widget child;
  final double radius;
  final bool clear;
  final bool interactive;

  @override
  State<KgGlass> createState() => _KgGlassState();
}

/// Inherit a user's reduced-transparency choice without moving app
/// preferences or provider subscriptions into a rendering primitive.
class KgGlassSettings extends InheritedWidget {
  const KgGlassSettings({super.key, required this.solid, required super.child});

  final bool solid;

  static bool solidOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KgGlassSettings>()?.solid ??
      false;

  @override
  bool updateShouldNotify(KgGlassSettings oldWidget) =>
      oldWidget.solid != solid;
}

class _KgGlassState extends State<KgGlass> {
  static Future<ui.FragmentProgram?>? _program;
  static final _blur = ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16);
  ui.FragmentShader? _shader;
  bool _requestedShader = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.clear &&
        !_solid &&
        !_requestedShader &&
        ui.ImageFilter.isShaderFilterSupported) {
      _requestedShader = true;
      (_program ??= _load()).then((program) {
        if (mounted && program != null) {
          setState(() => _shader = program.fragmentShader());
        }
      });
    }
  }

  static Future<ui.FragmentProgram?> _load() async {
    try {
      return await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
    } catch (error) {
      debugPrint('KGMusic: liquid glass unavailable; using blur ($error)');
      return null;
    }
  }

  bool get _solid =>
      MediaQuery.highContrastOf(context) || KgGlassSettings.solidOf(context);

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = _solid;
    final shader = _shader;
    // The parent clip constrains the sampled backdrop to the surface bounds.
    final radius = BorderRadius.circular(widget.radius);
    final tint = dark ? const Color(0xFF202024) : const Color(0xFFFAFAFD);
    final tintAlpha = solid
        ? 1.0
        : widget.clear && shader == null
        ? 0.70
        : 0.84;
    final surface = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: solid
              ? (dark ? const Color(0xFF62626B) : const Color(0xFF767680))
              : Colors.white.withValues(alpha: dark ? 0.24 : 0.80),
          width: 0.75,
        ),
      ),
      child: ColoredBox(
        color: tint.withValues(alpha: tintAlpha),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: solid
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0, 0.42, 1],
                    colors: [
                      Colors.white.withValues(alpha: dark ? 0.17 : 0.52),
                      Colors.transparent,
                      Colors.black.withValues(alpha: dark ? 0.12 : 0.04),
                    ],
                  ),
          ),
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
      ),
    );
    final ui.ImageFilter? filter;
    if (solid) {
      filter = null;
    } else if (shader != null && widget.clear) {
      // uSize and the first sampler are supplied by ImageFilter.shader.
      shader
        ..setFloat(2, 0.32)
        ..setFloat(3, widget.radius);
      filter = ui.ImageFilter.shader(shader);
    } else {
      filter = _blur;
    }
    final glass = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.32 : 0.13),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: filter == null
            ? surface
            : BackdropFilter(filter: filter, child: surface),
      ),
    );
    return widget.interactive
        ? KgLiquidResponse(radius: widget.radius, child: glass)
        : glass;
  }
}
