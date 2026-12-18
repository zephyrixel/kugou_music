import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// Choose a recipe by UI role, not by lightness of the screen behind it.
enum KgGlassRole {
  surface(0, 16, 0, 0.84, 0.84, 0),
  dock(0.40, 12, 2.0, 0.63, 0.69, 0.28),
  miniPlayer(0.40, 12, 2.0, 0.75, 0.77, 0.28),
  toolbar(0.27, 15, 2.7, 0.74, 0.77, 0.20),
  menu(0.34, 17, 3.4, 0.82, 0.85, 0.16);

  const KgGlassRole(
    this.bend,
    this.blur,
    this.frost,
    this.lightTint,
    this.darkTint,
    this.rim,
  );

  final double bend;
  final double blur;
  final double frost;
  final double lightTint;
  final double darkTint;
  final double rim;
}

/// Independently clipped material for floating chrome, never a scrolling cell.
///
/// Impeller can sample behind the glass in one filter pass. The blur fallback
/// keeps the same shape, contrast and child semantics on other backends.
class KgGlass extends StatefulWidget {
  const KgGlass({
    super.key,
    required this.child,
    this.radius = 999,
    this.role = KgGlassRole.surface,
    this.interactive = false,
    this.strength = 1,
  }) : assert(strength >= 0 && strength <= 1);

  final Widget child;
  final double radius;
  final KgGlassRole role;
  final bool interactive;

  /// Scales tint, rim, shadow and filtering without fading the child.
  final double strength;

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
  static final _blurs = {
    for (final role in KgGlassRole.values)
      role: ui.ImageFilter.blur(sigmaX: role.blur, sigmaY: role.blur),
  };
  ui.FragmentShader? _shader;
  bool _requestedShader = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _requestShader();
  }

  @override
  void didUpdateWidget(covariant KgGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.role != widget.role) _requestShader();
  }

  void _requestShader() {
    if (widget.role.bend > 0 &&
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
    final colors = KgColors.of(context);
    final solid = _solid;
    final shader = _shader;
    // The parent clip constrains the sampled backdrop to the surface bounds.
    final radius = BorderRadius.circular(widget.radius);
    // Choose a neutral surface before compositing; reflected album colors
    // come from the sampled backdrop, never from a hard-coded tinted sheet.
    final tint = colors.elevated;
    final role = widget.role;
    final strength = widget.strength;
    Color paint(Color color, double alpha) =>
        color.withValues(alpha: alpha * strength);
    final tintAlpha = solid ? 1.0 : (dark ? role.darkTint : role.lightTint);
    // Only blurred floating sheets use continuous corners. The refractive
    // roles still use the circular edge described by their shader.
    final continuous = role == KgGlassRole.surface;
    Decoration materialDecoration({
      BorderSide edge = BorderSide.none,
      List<BoxShadow>? shadows,
    }) => continuous
        ? ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: radius, side: edge),
            shadows: shadows,
          )
        : BoxDecoration(
            borderRadius: radius,
            border: edge.style == BorderStyle.none
                ? null
                : Border.fromBorderSide(edge),
            boxShadow: shadows,
          );
    final surface = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: materialDecoration(
        edge: BorderSide(
          color: solid
              ? paint(
                  dark ? const Color(0xFF62626B) : const Color(0xFF767680),
                  1,
                )
              : paint(Colors.white, dark ? 0.24 : 0.80),
          width: 0.75,
        ),
      ),
      child: ColoredBox(
        color: paint(tint, tintAlpha),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: solid
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0, 0.42, 1],
                    colors: [
                      paint(Colors.white, dark ? 0.17 : 0.52),
                      Colors.transparent,
                      paint(Colors.black, dark ? 0.12 : 0.04),
                    ],
                  ),
          ),
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
      ),
    );
    final ui.ImageFilter? filter;
    if (solid || strength == 0) {
      filter = null;
    } else if (shader != null && role.bend > 0) {
      // uSize and the first sampler are supplied by ImageFilter.shader.
      shader
        ..setFloat(2, role.bend)
        ..setFloat(3, widget.radius)
        ..setFloat(4, role.frost)
        ..setFloat(5, role.rim)
        ..setFloat(6, strength);
      filter = ui.ImageFilter.shader(shader);
    } else if (strength == 1) {
      filter = _blurs[role];
    } else {
      final sigma = role.blur * strength;
      filter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
    }
    final backdrop = solid
        ? surface
        : BackdropFilter(
            // Keep child focus and scroll state when the filter reaches
            // zero, but do not read the backdrop for a solid surface.
            enabled: filter != null,
            filter: filter ?? _blurs[role]!,
            child: surface,
          );
    final glass = DecoratedBox(
      decoration: materialDecoration(
        shadows: [
          BoxShadow(
            color: paint(Colors.black, dark ? 0.32 : 0.13),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: continuous
          ? ClipRSuperellipse(borderRadius: radius, child: backdrop)
          : ClipRRect(borderRadius: radius, child: backdrop),
    );
    return widget.interactive
        ? KgLiquidResponse(radius: widget.radius, child: glass)
        : glass;
  }
}
