import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Titles are never layered over each other. Keep the latest title readable
/// from its first frame, with a small settle rather than a full cross-fade.
class PlayerMetadataSwap extends StatelessWidget {
  const PlayerMetadataSwap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: KgMotion.fast,
      switchInCurve: KgMotion.standard,
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: Tween(begin: 0.8, end: 1.0).animate(animation),
        child: child,
      ),
      child: child,
    );
  }
}
