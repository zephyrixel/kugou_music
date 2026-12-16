import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';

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
    textPrimary: Color(0xFF161619),
    textMuted: Color(0xFF616169),
    divider: Color(0xFFDADAE0),
    borderSubtle: Color(0x16000000),
    borderHighlight: Color(0x1F000000),
    hover: Color(0x0B000000),
    pressed: Color(0x130068D7),
    focus: Color(0x290068D7),
    selected: Color(0x180068D7),
    disabled: Color(0xFF8A8A94),
    warning: Color(0xFF7B5000),
    error: Color(0xFFB91F34),
  );

  static const dark = KgColors._(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    elevated: Color(0xFF252528),
    elevatedHigh: Color(0xFF303033),
    accent: Color(0xFF58A9FF),
    onAccent: Color(0xFF001A36),
    accentSecondary: Color(0xFFB3D8FF),
    accentSoft: Color(0xFF142A44),
    textPrimary: Color(0xFFF6F6F8),
    textMuted: Color(0xFFADADB4),
    divider: Color(0xFF3A3A3E),
    borderSubtle: Color(0x1AFFFFFF),
    borderHighlight: Color(0x2BFFFFFF),
    hover: Color(0x0FFFFFFF),
    pressed: Color(0x2058A9FF),
    focus: Color(0x3058A9FF),
    selected: Color(0x2458A9FF),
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
  static const selected = LinearGradient(
    colors: [Color(0x2B0068D7), Color(0x0C0068D7)],
  );
  static const button = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x24FFFFFF), Color(0x00FFFFFF), Color(0x08000000)],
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
        secondaryContainer: colors.elevated,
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
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: colors.background,
    colorScheme: scheme,
    splashFactory: InkRipple.splashFactory,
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
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: colors.surface,
      indicatorColor: colors.accentSoft,
      elevation: 0,
      labelPadding: const EdgeInsets.only(top: 4),
      overlayColor: _controlOverlay(colors.accent),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? colors.accent
              : colors.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? colors.accent
              : colors.textMuted,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.accentSoft,
      selectedIconTheme: IconThemeData(color: colors.accent, size: 24),
      unselectedIconTheme: IconThemeData(color: colors.textMuted, size: 24),
      selectedLabelTextStyle: TextStyle(color: colors.accent, fontSize: 12),
      unselectedLabelTextStyle: TextStyle(
        color: colors.textMuted,
        fontSize: 12,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? colors.elevated
            : colors.surface,
      ),
      hintStyle: TextStyle(color: colors.textMuted, fontSize: 14),
      labelStyle: TextStyle(color: colors.textMuted, fontSize: 14),
      helperStyle: TextStyle(color: colors.textMuted, height: 1.4),
      errorStyle: TextStyle(color: colors.error, height: 1.4),
      errorMaxLines: 3,
      prefixIconColor: colors.textMuted,
      suffixIconColor: colors.textMuted,
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: KgSpacing.md,
        vertical: KgSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide(color: colors.borderHighlight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide(color: colors.accent, width: 1.4),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide(color: colors.borderSubtle),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide(color: colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        borderSide: BorderSide(color: colors.error, width: 1.4),
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.elevated,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.large),
        side: BorderSide(color: colors.borderSubtle),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.textMuted,
      textColor: colors.textPrimary,
      minTileHeight: 64,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      titleTextStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: colors.textPrimary,
        height: 1.4,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 13,
        color: colors.textMuted,
        height: 1.4,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.borderSubtle,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            disabledForegroundColor: colors.disabled,
            disabledBackgroundColor: colors.elevatedHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KgRadii.medium),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ).copyWith(
            overlayColor: _controlOverlay(colors.onAccent),
            foregroundBuilder: _buttonFeedback,
            backgroundBuilder: _buttonSheen,
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            foregroundColor: colors.textPrimary,
            disabledForegroundColor: colors.disabled,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KgRadii.medium),
            ),
          ).copyWith(
            overlayColor: _controlOverlay(colors.accent),
            foregroundBuilder: _buttonFeedback,
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.focused)
                    ? colors.accent
                    : states.contains(WidgetState.disabled)
                    ? colors.borderSubtle
                    : colors.borderHighlight,
              ),
            ),
          ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style:
          IconButton.styleFrom(
            minimumSize: const Size.square(48),
            foregroundColor: colors.textPrimary,
            disabledForegroundColor: colors.disabled,
          ).copyWith(
            overlayColor: _controlOverlay(colors.accent),
            foregroundBuilder: _buttonFeedback,
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
          TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            disabledForegroundColor: colors.disabled,
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ).copyWith(
            overlayColor: _controlOverlay(colors.accent),
            foregroundBuilder: _buttonFeedback,
          ),
    ),
    tabBarTheme: TabBarThemeData(
      dividerColor: Colors.transparent,
      indicatorColor: colors.accent,
      labelColor: colors.textPrimary,
      unselectedLabelColor: colors.textMuted,
      labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      indicatorSize: TabBarIndicatorSize.label,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.elevated,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: colors.borderHighlight,
      dragHandleSize: Size(32, 4),
      modalBarrierColor: Color(0x99000000),
      constraints: BoxConstraints(maxWidth: 560),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(KgRadii.hero)),
        side: BorderSide(color: colors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.elevated,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: colors.textPrimary,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14,
        height: 1.5,
        color: colors.textMuted,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.large),
        side: BorderSide(color: colors.borderHighlight),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.elevatedHigh,
      contentTextStyle: TextStyle(
        color: colors.textPrimary,
        fontWeight: FontWeight.w400,
        height: 1.35,
      ),
      actionTextColor: colors.accent,
      closeIconColor: Colors.white,
      behavior: SnackBarBehavior.floating,
      elevation: 4,
      insetPadding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        side: BorderSide(color: colors.borderHighlight),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: colors.accent,
      inactiveTrackColor: colors.divider,
      secondaryActiveTrackColor: Color(0x60FFFFFF),
      thumbColor: colors.accent,
      overlayColor: Color(0x280068D7),
      trackHeight: 3,
      thumbShape: RoundSliderThumbShape(
        enabledThumbRadius: 5,
        disabledThumbRadius: 4,
      ),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
      trackShape: RoundedRectSliderTrackShape(),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.accent,
      linearTrackColor: colors.divider,
      circularTrackColor: colors.divider,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.elevatedHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      menuPadding: const EdgeInsets.symmetric(vertical: 8),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 14,
          height: 1.4,
          color: states.contains(WidgetState.disabled)
              ? colors.disabled
              : colors.textPrimary,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
        side: BorderSide(color: colors.borderHighlight),
      ),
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
    switchTheme: SwitchThemeData(
      overlayColor: _controlOverlay(colors.accent),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : colors.borderHighlight,
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      expansionAnimationStyle: const AnimationStyle(
        duration: KgMotion.medium,
        curve: KgMotion.standard,
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      iconColor: colors.accent,
      collapsedIconColor: colors.textMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KgRadii.medium),
      ),
      clipBehavior: Clip.antiAlias,
    ),
  );
}

Widget _buttonFeedback(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => KgPressFeedback(states: states, child: child ?? const SizedBox.shrink());

Widget _buttonSheen(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => Ink(
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(KgRadii.medium),
    gradient: states.contains(WidgetState.disabled) ? null : KgGradients.button,
  ),
  child: child,
);

WidgetStateProperty<Color?> _controlOverlay(Color color) =>
    WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return Colors.transparent;
      if (states.contains(WidgetState.focused)) {
        return color.withValues(alpha: 0.18);
      }
      if (states.contains(WidgetState.pressed)) {
        return color.withValues(alpha: 0.12);
      }
      if (states.contains(WidgetState.hovered)) {
        return color.withValues(alpha: 0.06);
      }
      return null;
    });
