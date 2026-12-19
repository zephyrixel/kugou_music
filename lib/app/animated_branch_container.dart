import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Keeps branch navigators alive while animating bottom-navigation switches.
class AnimatedBranchContainer extends StatelessWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final duration = KgMotion.resolve(context, KgMotion.navigation);
    final direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var index = 0; index < children.length; index++)
            _AnimatedBranch(
              key: ValueKey(index),
              active: index == currentIndex,
              displacement: (index < currentIndex ? -16.0 : 16.0) * direction,
              duration: duration,
              child: children[index],
            ),
        ],
      ),
    );
  }
}

class _AnimatedBranch extends StatefulWidget {
  const _AnimatedBranch({
    super.key,
    required this.active,
    required this.displacement,
    required this.duration,
    required this.child,
  });

  final bool active;
  final double displacement;
  final Duration duration;
  final Widget child;

  @override
  State<_AnimatedBranch> createState() => _AnimatedBranchState();
}

class _AnimatedBranchState extends State<_AnimatedBranch> {
  late final FocusScopeNode _focusScopeNode = FocusScopeNode(
    debugLabel: 'navigation-branch',
  );

  @override
  void didUpdateWidget(covariant _AnimatedBranch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active && _focusScopeNode.hasFocus) {
      _focusScopeNode.unfocus(disposition: UnfocusDisposition.scope);
    }
  }

  @override
  void dispose() {
    _focusScopeNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusScope(
    node: _focusScopeNode,
    canRequestFocus: widget.active,
    skipTraversal: !widget.active,
    descendantsAreFocusable: widget.active,
    descendantsAreTraversable: widget.active,
    // Keep the navigator mounted, but do not paint inactive branches. A
    // fractional-opacity layer around a branch switches premium glass away
    // from live backdrop sampling.
    child: Offstage(
      offstage: !widget.active,
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: widget.active ? 0.0 : widget.displacement,
          end: widget.active ? 0.0 : widget.displacement,
        ),
        duration: widget.active ? widget.duration : Duration.zero,
        curve: KgMotion.standard,
        builder: (context, dx, child) =>
            Transform.translate(offset: Offset(dx, 0), child: child),
        child: HeroMode(
          enabled: widget.active,
          child: TickerMode(
            enabled: widget.active,
            child: RepaintBoundary(child: widget.child),
          ),
        ),
      ),
    ),
  );
}
