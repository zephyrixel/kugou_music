import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Separates toolbar chrome from the scrolling content below without painting
/// optical glass across an entire row. Full-strength tint behind the text keeps
/// it legible as content fades back in at the lower edge.
class KgScrollEdge extends StatelessWidget {
  const KgScrollEdge({
    super.key,
    required this.progress,
    required this.child,
    this.joinBelow = 0,
  });

  final double progress;
  final Widget child;

  /// Removes the bottom fade as adjacent pinned chrome joins this surface.
  final double joinBelow;

  @override
  Widget build(BuildContext context) {
    final base = KgColors.of(context).background;
    final solid = KgGlassSettings.solidOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? base : null,
        gradient: solid || progress == 0
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.74, 1],
                colors: [
                  base.withValues(alpha: progress),
                  base.withValues(alpha: progress),
                  base.withValues(alpha: (0.23 + 0.77 * joinBelow) * progress),
                ],
              ),
      ),
      child: child,
    );
  }
}

/// One title and one action group across both scroll states. This is driven by
/// the sliver's geometry, not independent animations that can lag a reversal.
class KgLargeTitleSliver extends StatelessWidget {
  const KgLargeTitleSliver({
    super.key,
    required this.title,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _LargeTitleDelegate(
        title: title,
        actions: actions,
        large: type.headlineLarge!,
        compact: type.titleLarge!,
        scale: MediaQuery.textScalerOf(context),
        reduceMotion: MediaQuery.disableAnimationsOf(context),
      ),
    );
  }
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  const _LargeTitleDelegate({
    required this.title,
    required this.actions,
    required this.large,
    required this.compact,
    required this.scale,
    required this.reduceMotion,
  });

  final String title;
  final List<Widget> actions;
  final TextStyle large;
  final TextStyle compact;
  final TextScaler scale;
  final bool reduceMotion;

  double _lineHeight(TextStyle style) =>
      scale.scale(style.fontSize!) * style.height!;

  @override
  double get minExtent => math.max(52, _lineHeight(compact) + 16);
  @override
  double get maxExtent => math.max(minExtent + 28, _lineHeight(large) + 36);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final progress = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    // Reduced motion uses a single discrete typography handoff. The attached
    // edge still follows the finger, so content never jumps to a new offset.
    final type = reduceMotion ? (progress < .5 ? 0.0 : 1.0) : progress;
    return KgScrollEdge(
      progress: progress,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KgSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle.lerp(large, compact, type),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_LargeTitleDelegate oldDelegate) =>
      title != oldDelegate.title ||
      actions != oldDelegate.actions ||
      large != oldDelegate.large ||
      compact != oldDelegate.compact ||
      scale != oldDelegate.scale ||
      reduceMotion != oldDelegate.reduceMotion;
}
