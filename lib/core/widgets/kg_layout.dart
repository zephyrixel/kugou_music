import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class KgPageHeader extends StatelessWidget {
  const KgPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 14),
  }) : assert(subtitle == null || subtitleWidget == null);

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineLarge),
              if (subtitle != null || subtitleWidget != null) ...[
                const SizedBox(height: 5),
                subtitleWidget ??
                    Text(
                      subtitle!,
                      style: TextStyle(color: KgColors.of(context).textMuted),
                    ),
              ],
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}

class KgSectionHeader extends StatelessWidget {
  const KgSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(
                subtitle!,
                style: TextStyle(
                  color: KgColors.of(context).textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
      ?action,
    ],
  );
}

class KgSurface extends StatelessWidget {
  const KgSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KgSpacing.lg),
    this.color,
    this.radius = KgRadii.large,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => GlassContainer.card(
    color: color ?? KgColors.of(context).surface,
    shape: LiquidRoundedSuperellipse(borderRadius: radius),
    surfaceStyle: GlassSurfaceStyle.solid,
    clipBehavior: Clip.antiAlias,
    padding: gradient == null ? padding : EdgeInsets.zero,
    child: gradient == null
        ? child
        : DecoratedBox(
            decoration: BoxDecoration(gradient: gradient),
            child: Padding(padding: padding, child: child),
          ),
  );
}

/// A content card whose interaction effects come from the package's button.
class KgInteractiveSurface extends StatelessWidget {
  const KgInteractiveSurface({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(KgSpacing.md),
    this.gradient,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final body = KgSurface(padding: padding, gradient: gradient, child: child);
    final action = onTap;
    if (action == null) return body;
    return GlassButton.custom(
      onTap: action,
      style: GlassButtonStyle.transparent,
      shape: const LiquidRoundedSuperellipse(borderRadius: KgRadii.large),
      child: body,
    );
  }
}

class KgContentWidth extends StatelessWidget {
  const KgContentWidth({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth ?? KgBreakpoints.contentMaxWidth,
      ),
      child: child,
    ),
  );
}
