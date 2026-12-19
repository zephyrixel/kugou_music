import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// The package's grouped row with KGMusic typography and minimum row height.
/// Artwork and longer text can grow without introducing additional glass layers.
class KgGlassRow extends StatelessWidget {
  const KgGlassRow({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.minimumHeight = 64,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 6,
    ),
  });

  final Widget title;
  final Widget? leading;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double minimumHeight;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minimumHeight),
      child: GlassListTile(
        contentPadding: contentPadding,
        leading: leading,
        leadingIconColor: colors.textMuted,
        title: title,
        titleStyle: TextStyle(
          color: colors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
        subtitle: subtitle,
        subtitleStyle: TextStyle(
          color: colors.textMuted,
          fontSize: 13,
          height: 1.4,
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
