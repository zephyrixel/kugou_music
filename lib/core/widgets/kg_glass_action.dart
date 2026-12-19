import 'package:flutter/material.dart' show Tooltip;
import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

enum KgGlassActionKind { plain, secondary, primary }

/// App action sizing, tint and accessible labels around the library's button.
/// The package owns every surface, press, hover and focus effect.
class KgGlassAction extends StatelessWidget {
  const KgGlassAction({
    super.key,
    required this.onPressed,
    required Widget this.child,
    this.kind = KgGlassActionKind.plain,
    this.tooltip,
    this.minimumSize,
    this.foregroundColor,
    this.disabledForegroundColor,
    this.backgroundColor,
    this.padding,
    this.textStyle,
    this.focusNode,
    this.onLongPress,
    this.isSelected,
  }) : icon = null,
       iconSize = null;

  const KgGlassAction.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    Widget? label,
    this.kind = KgGlassActionKind.plain,
    this.tooltip,
    this.minimumSize,
    this.foregroundColor,
    this.disabledForegroundColor,
    this.backgroundColor,
    this.padding,
    this.textStyle,
    this.focusNode,
    this.onLongPress,
    this.isSelected,
    this.iconSize,
  }) : child = label;

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Widget? child;
  final Widget? icon;
  final double? iconSize;
  final KgGlassActionKind kind;
  final String? tooltip;
  final Size? minimumSize;
  final Color? foregroundColor;
  final Color? disabledForegroundColor;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;
  final TextStyle? textStyle;
  final FocusNode? focusNode;
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final enabled = onPressed != null || onLongPress != null;
    final solid =
        KgGlassSettings.solidOf(context) ||
        MediaQuery.highContrastOf(context) ||
        backgroundColor != null;
    final style = switch (kind) {
      KgGlassActionKind.plain => GlassButtonStyle.transparent,
      KgGlassActionKind.secondary => GlassButtonStyle.filled,
      KgGlassActionKind.primary => GlassButtonStyle.prominent,
    };
    final contentColor = enabled
        ? foregroundColor ??
              (kind == KgGlassActionKind.primary
                  ? (colors.accent.computeLuminance() > 0.55
                        ? const Color(0xFF000000)
                        : const Color(0xFFFFFFFF))
                  : colors.textPrimary)
        : disabledForegroundColor ?? colors.disabled;
    final minimum = minimumSize ?? const Size(48, 48);
    final iconOnly = icon != null && child == null;
    Widget content = switch ((icon, child)) {
      (final glyph?, final label?) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          glyph,
          const SizedBox(width: 6),
          Flexible(child: label),
        ],
      ),
      (final glyph?, null) => glyph,
      (null, final label?) => label,
      _ => const SizedBox.shrink(),
    };
    content = DefaultTextStyle.merge(
      style: (textStyle ?? const TextStyle(fontWeight: FontWeight.w600))
          .copyWith(color: contentColor),
      child: IconTheme.merge(
        data: IconThemeData(
          color: contentColor,
          size: iconSize ?? (iconOnly ? 24 : 18),
        ),
        child: content,
      ),
    );
    Widget result = GlassButton.custom(
      enabled: enabled,
      onTap: onPressed ?? _ignoreTap,
      focusNode: focusNode,
      isSelected: isSelected,
      label: iconOnly ? tooltip ?? '' : '',
      style: style,
      shape: iconOnly && minimum.width == minimum.height
          ? const LiquidOval()
          : const LiquidRoundedSuperellipse(borderRadius: 1000),
      surfaceStyle: solid ? GlassSurfaceStyle.solid : null,
      color: backgroundColor,
      tintColor: kind == KgGlassActionKind.primary ? colors.accent : null,
      interactionScale: 1.035,
      stretch: 0.12,
      persistPressOnDrag: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: minimum.width,
          minHeight: minimum.height,
        ),
        child: Padding(
          padding:
              padding ??
              (iconOnly
                  ? const EdgeInsets.all(8)
                  : const EdgeInsets.symmetric(horizontal: 12)),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            widthFactor: 1,
            child: content,
          ),
        ),
      ),
    );
    if (onLongPress case final action?) {
      result = Semantics(
        onLongPress: action,
        child: GestureDetector(
          onLongPress: action,
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          child: result,
        ),
      );
    }
    if (tooltip case final message?) {
      result = Tooltip(
        message: message,
        excludeFromSemantics: true,
        child: result,
      );
    }
    return result;
  }

  static void _ignoreTap() {}
}
