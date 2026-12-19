import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:kgmusic/core/design_system/kg_tokens.dart';

const kgSystemUiOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
  systemNavigationBarDividerColor: Colors.transparent,
);

/// Semantic colors shared by content, controls, and accessibility surfaces.
@immutable
final class KgColors {
  const KgColors._({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.elevatedHigh,
    required this.accent,
    required this.onAccent,
    required this.accentSecondary,
    required this.accentSoft,
    required this.accentHighContrast,
    required this.textPrimary,
    required this.textMuted,
    required this.divider,
    required this.borderSubtle,
    required this.borderHighlight,
    required this.hover,
    required this.pressed,
    required this.focus,
    required this.selected,
    required this.disabled,
    required this.warning,
    required this.error,
  });

  static const brand = Color(0xFFE7B36A);

  static KgColors of(BuildContext context) =>
      forBrightness(Theme.of(context).brightness);

  static KgColors forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static const light = KgColors._(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF2F2F7),
    elevated: Color(0xFFFFFFFF),
    elevatedHigh: Color(0xFFE9E9EF),
    accent: Color(0xFF0068D7),
    onAccent: Color(0xFFFFFFFF),
    accentSecondary: Color(0xFF0053AF),
    accentSoft: Color(0xFFE6F0FC),
    accentHighContrast: Color(0xFF00509F),
    textPrimary: Color(0xFF111113),
    textMuted: Color(0xFF626268),
    divider: Color(0xFFE8E8EB),
    borderSubtle: Color(0x16000000),
    borderHighlight: Color(0x1F000000),
    hover: Color(0x0B000000),
    pressed: Color(0x130068D7),
    focus: Color(0x290068D7),
    selected: Color(0x12000000),
    disabled: Color(0xFF8A8A94),
    warning: Color(0xFF7B5000),
    error: Color(0xFFB91F34),
  );

  static const dark = KgColors._(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    elevated: Color(0xFF242426),
    elevatedHigh: Color(0xFF303032),
    accent: Color(0xFF58A9FF),
    onAccent: Color(0xFF001A36),
    accentSecondary: Color(0xFFB3D8FF),
    accentSoft: Color(0xFF142A44),
    accentHighContrast: Color(0xFFA6D3FF),
    textPrimary: Color(0xFFF5F5F7),
    textMuted: Color(0xFFABABB0),
    divider: Color(0xFF2F2F31),
    borderSubtle: Color(0x1AFFFFFF),
    borderHighlight: Color(0x2BFFFFFF),
    hover: Color(0x0FFFFFFF),
    pressed: Color(0x2058A9FF),
    focus: Color(0x3058A9FF),
    selected: Color(0x25FFFFFF),
    disabled: Color(0xFF6D6D77),
    warning: Color(0xFFFFCF7A),
    error: Color(0xFFFF7C86),
  );

  final Color background;
  final Color surface;
  final Color elevated;
  final Color elevatedHigh;
  final Color accent;
  final Color onAccent;
  final Color accentSecondary;
  final Color accentSoft;
  final Color accentHighContrast;
  final Color textPrimary;
  final Color textMuted;
  final Color divider;
  final Color borderSubtle;
  final Color borderHighlight;
  final Color hover;
  final Color pressed;
  final Color focus;
  final Color selected;
  final Color disabled;
  final Color warning;
  final Color error;
}

/// Translucent ink decorations keep press/focus feedback above the surface.
abstract final class KgGradients {
  static const surface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x09FFFFFF), Color(0x00FFFFFF)],
  );
  static const warm = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x240068D7), Color(0x080068D7), Color(0x00E7B36A)],
  );
}

SystemUiOverlayStyle kgSystemUiOverlayFor(Brightness brightness) =>
    brightness == Brightness.dark
    ? kgSystemUiOverlayStyle
    : kgSystemUiOverlayStyle.copyWith(
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.dark,
      );

ThemeData buildKgTheme({Brightness brightness = Brightness.light}) {
  final colors = KgColors.forBrightness(brightness);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: colors.accent,
        brightness: brightness,
        surface: colors.surface,
      ).copyWith(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        primaryContainer: colors.accentSoft,
        onPrimaryContainer: colors.accent,
        secondary: colors.accentSecondary,
        onSecondary: colors.onAccent,
        secondaryContainer: colors.elevatedHigh,
        onSecondaryContainer: colors.textPrimary,
        onSurface: colors.textPrimary,
        onSurfaceVariant: colors.textMuted,
        surface: colors.surface,
        surfaceContainer: colors.elevated,
        surfaceContainerHigh: colors.elevatedHigh,
        outlineVariant: colors.divider,
        error: colors.error,
      );
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: colors.background,
    colorScheme: scheme,
    splashFactory: NoSplash.splashFactory,
    hoverColor: colors.hover,
    focusColor: colors.focus,
    splashColor: colors.pressed,
    highlightColor: const Color(0x08FFFFFF),
    disabledColor: colors.disabled,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accent,
      selectionColor: colors.accent.withValues(alpha: 0.28),
      selectionHandleColor: colors.accent,
    ),
    visualDensity: VisualDensity.standard,
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 0,
        color: colors.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0,
        color: colors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0,
        color: colors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: colors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
        letterSpacing: 0,
        color: colors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
        letterSpacing: 0,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.5,
        color: colors.textPrimary,
        letterSpacing: 0,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.5,
        color: colors.textPrimary,
        letterSpacing: 0,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.4,
        color: colors.textMuted,
        letterSpacing: 0,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
    ),
    appBarTheme: AppBarTheme(
      systemOverlayStyle: kgSystemUiOverlayFor(brightness),
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: colors.textPrimary,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.borderSubtle,
      thickness: 1,
      space: 1,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      textStyle: TextStyle(fontSize: 12, color: colors.textPrimary),
      decoration: BoxDecoration(
        color: colors.elevatedHigh,
        borderRadius: BorderRadius.circular(KgRadii.small),
        border: Border.all(color: colors.borderHighlight),
      ),
    ),
  );
}
