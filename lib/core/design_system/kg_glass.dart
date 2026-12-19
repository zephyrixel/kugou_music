import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// Choose a recipe by UI role, not by lightness of the screen behind it.
enum KgGlassRole {
  surface(0, 16, 0, 0.84, 0.84, 0),
  dock(0.40, 12, 0, 0.63, 0.69, 0.28, bodyFrostRadius: 0.76),
  miniPlayer(0.40, 12, 0, 0.75, 0.77, 0.28, bodyFrostRadius: 0.86),
  toolbar(0.27, 15, 1.5, 0.74, 0.77, 0.20),
  menu(0.34, 17, 1.85, 0.82, 0.85, 0.16);

  const KgGlassRole(
    this.bend,
    this.blur,
    this.frostSigma,
    this.lightTint,
    this.darkTint,
    this.rim, {
    this.bodyFrostRadius,
  });

  final double bend;
  final double blur;
  final double frostSigma;
  final double lightTint;
  final double darkTint;
  final double rim;

  /// Clear chrome reconstructs nearby texels in the shader using this dp radius.
  /// This replaces rather than stacks with [frostSigma].
  final double? bodyFrostRadius;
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
    this.dockLift = 0,
  }) : assert(strength >= 0 && strength <= 1);

  final Widget child;
  final double radius;
  final KgGlassRole role;
  final bool interactive;

  /// Scales tint, rim, shadow and filtering without fading the child.
  final double strength;

  /// Paint-only press input for the floating dock tray.
  final double dockLift;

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
  static final _frosts = {
    for (final role in KgGlassRole.values)
      if (role.frostSigma > 0)
        role: ui.ImageFilter.blur(
          sigmaX: role.frostSigma,
          sigmaY: role.frostSigma,
        ),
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
    final role = widget.role;
    final strength = widget.strength;
    final dockLift = role == KgGlassRole.dock && !solid ? widget.dockLift : 0.0;
    final tint = dark && dockLift > 0
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.055 * dockLift),
            colors.elevated,
          )
        : colors.elevated;
    Color paint(Color color, double alpha) =>
        color.withValues(alpha: alpha * strength);
    final tintAlpha = solid
        ? 1.0
        : (dark ? role.darkTint : role.lightTint) *
              (dark ? 1 - 0.025 * dockLift : 1);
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
        edge: solid
            ? BorderSide(
                color: paint(
                  dark ? const Color(0xFF62626B) : const Color(0xFF767680),
                  1,
                ),
                width: 0.75,
              )
            : BorderSide.none,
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
                      paint(
                        Colors.white,
                        (dark ? 0.08 : 0.15) + 0.08 * dockLift,
                      ),
                      dockLift == 0
                          ? Colors.transparent
                          : paint(
                              Colors.white,
                              (dark ? 0.012 : 0.10) * dockLift,
                            ),
                      paint(Colors.black, dark ? 0.07 : 0.03),
                    ],
                  ),
          ),
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
      ),
    );
    final Widget backdrop;
    if (solid) {
      backdrop = surface;
    } else {
      final sigma = role.blur * strength;
      final blur = strength == 1
          ? _blurs[role]!
          : ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
      // Keep the render object (and descendant focus/scroll state) when
      // the asynchronously loaded shader becomes available or strength is 0.
      backdrop = KgGlassBackdrop(
        shader: role.bend > 0 ? shader : null,
        fallback: blur,
        radius: widget.radius,
        bend: role.bend,
        frost: _frosts[role],
        bodyFrostRadius: role.bodyFrostRadius,
        rim: role.rim + 0.06 * dockLift,
        strength: strength,
        child: surface,
      );
    }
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
