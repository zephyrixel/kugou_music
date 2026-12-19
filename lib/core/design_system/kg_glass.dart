import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// KGMusic's accessibility preference, applied to library controls and chrome.
class KgGlassSettings extends StatelessWidget {
  const KgGlassSettings({
    super.key,
    required this.solid,
    this.rendering = GlassRendering.automatic,
    required this.child,
  });

  final bool solid;
  final GlassRendering rendering;
  final Widget child;

  static bool solidOf(BuildContext context) =>
      glass.GlassAccessibilityData.of(context).reduceTransparency;

  // Same capability check that AdaptiveGlass uses for its premium path.
  static bool get supportsQualitySelection =>
      !kIsWeb && ui.ImageFilter.isShaderFilterSupported;

  @override
  Widget build(BuildContext context) {
    final reduceTransparency = solid || MediaQuery.highContrastOf(context);
    final quality = switch (rendering) {
      GlassRendering.automatic => null,
      GlassRendering.standard => glass.GlassQuality.standard,
      GlassRendering.premium => glass.GlassQuality.premium,
    };
    const native = glass.GlassThemeData.ios27();
    final theme =
        quality == null || reduceTransparency || !supportsQualitySelection
        ? native
        : glass.GlassThemeData(
            light: native.light.copyWith(quality: quality),
            dark: native.dark.copyWith(quality: quality),
          );
    return glass.LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: theme,
      child: glass.GlassAccessibilityScope(
        reduceTransparency: reduceTransparency,
        child: child,
      ),
    );
  }
}

/// A library platter for chrome whose content is not itself a control.
class KgGlassPanel extends StatelessWidget {
  const KgGlassPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const shape = glass.LiquidRoundedSuperellipse(borderRadius: 1000);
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
