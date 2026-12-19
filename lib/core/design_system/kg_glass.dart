import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// KGMusic's accessibility preference, applied to library controls and chrome.
class KgGlassSettings extends StatelessWidget {
  const KgGlassSettings({super.key, required this.solid, required this.child});

  final bool solid;
  final Widget child;

  static bool solidOf(BuildContext context) =>
      glass.GlassAccessibilityData.of(context).reduceTransparency;

  @override
  Widget build(BuildContext context) => glass.GlassAccessibilityScope(
    reduceTransparency: solid || MediaQuery.highContrastOf(context),
    child: child,
  );
}

/// A library platter for chrome whose content is not itself a control.
class KgGlassPanel extends StatelessWidget {
  const KgGlassPanel({super.key, required this.child, this.radius = 1000});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = glass.LiquidRoundedSuperellipse(borderRadius: radius);
    if (KgGlassSettings.solidOf(context)) {
      return glass.GlassContainer.card(
        shape: shape,
        surfaceStyle: glass.GlassSurfaceStyle.solid,
        color: KgColors.of(context).elevated,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    return glass.GlassContainer(
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
