import 'package:flutter/material.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// A custom transition page that can also animate the route below it.
class DelegatedCustomTransitionPage<T> extends CustomTransitionPage<T> {
  const DelegatedCustomTransitionPage({
    required super.child,
    required super.transitionsBuilder,
    required this.delegatedTransitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    super.maintainState,
    super.fullscreenDialog,
    super.opaque,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final DelegatedTransitionBuilder delegatedTransitionsBuilder;

  @override
  Route<T> createRoute(BuildContext context) =>
      _DelegatedCustomTransitionPageRoute<T>(this);
}

class PlayerTransitionPage<T> extends DelegatedCustomTransitionPage<T> {
  const PlayerTransitionPage({
    required super.child,
    super.key,
    bool reduceMotion = false,
    this.dockFrame,
    this.dockAnchor,
  }) : super(
         transitionDuration: reduceMotion
             ? Duration.zero
             : KgMotion.playerEnter,
         reverseTransitionDuration: reduceMotion
             ? Duration.zero
             : KgMotion.slow,
         transitionsBuilder: _buildPlayerTransition,
         delegatedTransitionsBuilder: _buildPlayerDelegatedTransition,
       );

  @override
  Route<T> createRoute(BuildContext context) => _PlayerPageRoute<T>(this);

  final Object? dockFrame;
  final PlayerDockAnchor? dockAnchor;
}

/// Opts only the header and cover into the route's dismiss gesture. Lyrics and
/// playback controls retain their own scrolling and seeking gestures.
class PlayerDismissRegion extends StatelessWidget {
  const PlayerDismissRegion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = context
        .dependOnInheritedWidgetOfExactType<_PlayerRouteScope>()
        ?.route;
    if (route == null) return child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      // DragGestureRecognizer reports onEnd for a pointer cancellation after
      // accepting the arena. Treat a system/OS cancellation as a real cancel.
      onPointerCancel: (_) => route.endDrag(0, cancelled: true),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => route.beginDrag(
          PlayerDockFrame.viewportOf(context),
          reduceMotion: reduceMotion,
        ),
        onVerticalDragUpdate: (details) => route.updateDrag(details.delta.dy),
        onVerticalDragEnd: (details) =>
            route.endDrag(details.primaryVelocity ?? 0),
        onVerticalDragCancel: () => route.endDrag(0, cancelled: true),
        child: child,
      ),
    );
  }
}

class _PlayerRouteScope extends InheritedWidget {
  const _PlayerRouteScope({required this.route, required super.child});
  final _PlayerPageRoute<dynamic> route;

  @override
  bool updateShouldNotify(_PlayerRouteScope oldWidget) =>
      route != oldWidget.route;
}

class _PlayerPageRoute<T> extends _DelegatedCustomTransitionPageRoute<T> {
  _PlayerPageRoute(this._playerPage) : super(_playerPage);

  final PlayerTransitionPage<T> _playerPage;

  double _dragExtent = 1;
  double _dragStartProgress = 1;
  double _dragProgress = 1;
  bool _dragWithoutMotion = false;
  double _dismissVelocity = 0;
  bool _dragging = false;
  NavigatorState? _gestureNavigator;

  // The route, Hero and underlay now see the same progress. Applying another
  // easing to the SlideTransition would jump when the finger took over.
  @override
  Simulation? createSimulation({required bool forward}) {
    if (transitionDuration == Duration.zero) return null;
    return _settle(
      controller!.value,
      forward ? 1 : 0,
      forward ? 0 : _dismissVelocity,
    );
  }

  void beginDrag(Size viewport, {required bool reduceMotion}) {
    if (!isCurrent || _dragging || popDisposition != RoutePopDisposition.pop) {
      return;
    }
    _dragExtent =
        (_liveDock(viewport)?.top ??
                PlayerDockFrame.resolve(_playerPage.dockFrame, viewport)?.top ??
                viewport.height)
            .clamp(1, double.infinity);
    _dragProgress = _dragStartProgress = controller!.value;
    _dragging = true;
    // Reduced motion removes the spatial transition, not the dismiss gesture.
    _dragWithoutMotion = reduceMotion;
    if (reduceMotion) return;
    controller!
      ..removeStatusListener(_finishGesture)
      // Complete the route's push Future if we interrupt its entrance.
      ..stop(canceled: false);
    if (_gestureNavigator == null) {
      final progress = controller!.value;
      // HeroController diverts a still-open push flight only when the route
      // reports reverse. Establish direction without advancing a frame.
      if (progress < 1 && controller!.status == AnimationStatus.forward) {
        controller!
          ..animateBackWith(_settle(progress, 0, 0))
          ..stop(canceled: false);
      }
      _gestureNavigator = navigator;
      _gestureNavigator!.didStartUserGesture();
    }
  }

  void updateDrag(double delta) {
    if (!_dragging) return;
    _dragProgress = (_dragProgress - delta / _dragExtent).clamp(0, 1);
    if (!_dragWithoutMotion) controller!.value = _dragProgress;
  }

  void endDrag(double velocity, {bool cancelled = false}) {
    if (!_dragging) return;
    _dragging = false;
    final startingVelocity = cancelled ? 0.0 : -velocity / _dragExtent;
    final progress = _dragProgress;
    final projected = progress + startingVelocity * 0.13;
    final shouldDismiss =
        !cancelled && _dragStartProgress - projected > 0.21 && isCurrent;
    if (_dragWithoutMotion) {
      if (shouldDismiss) navigator!.pop();
      return;
    }
    controller!.addStatusListener(_finishGesture);
    if (shouldDismiss) {
      _dismissVelocity = startingVelocity;
      navigator!.pop();
    } else if (progress < 1) {
      controller!.animateWith(_settle(progress, 1, startingVelocity));
    } else {
      // A cancellation before the first delta can leave the value at 1
      // with a reverse status. Restore completed so ModalRoute accepts taps.
      controller!.value = 1;
    }
    if (!controller!.isAnimating) _stopGesture();
  }

  static SpringSimulation _settle(
    double value,
    double target,
    double velocity,
  ) {
    const angularRate = 23.0;
    // A critically damped return stays on the same side of the target.
    // Bound velocity by remaining distance so it doesn't overshoot near rest.
    final distance = target - value;
    final speed = (angularRate * distance.abs()).clamp(0.0, 7.0);
    return SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: angularRate * angularRate,
      ),
      value,
      target,
      velocity.clamp(-speed, speed),
      tolerance: const Tolerance(distance: 0.0005, velocity: 0.01),
      snapToEnd: true,
    );
  }

  void _finishGesture(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _stopGesture();
    }
  }

  void _stopGesture() {
    controller?.removeStatusListener(_finishGesture);
    _gestureNavigator?.didStopUserGesture();
    _gestureNavigator = null;
    _dragging = false;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _PlayerRouteScope(
    route: this,
    child: super.buildPage(context, animation, secondaryAnimation),
  );

  Rect? _liveDock(Size viewport) => _playerPage.dockAnchor?.resolve(viewport);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _buildPlayerTransition(
    context,
    animation,
    secondaryAnimation,
    child,
    dockFrame: _playerPage.dockFrame,
    liveDock: _playerPage.dockAnchor == null ? null : _liveDock,
  );

  @override
  void dispose() {
    _stopGesture();
    super.dispose();
  }
}

Widget _buildPlayerTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child, {
  Object? dockFrame,
  Rect? Function(Size viewport)? liveDock,
}) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  if (dockFrame == null && liveDock == null) {
    return _plainPlayerSlide(animation, child);
  }
  return LayoutBuilder(
    builder: (context, constraints) => _PlayerDockFlight(
      animation: animation,
      area: Offset.zero & constraints.biggest,
      entrance: PlayerDockFrame.resolve(dockFrame, constraints.biggest),
      liveDock: liveDock,
      child: child,
    ),
  );
}

/// Advance from the last drawn frame toward the latest visible target. The
/// previous progress is the denominator, so even a moving dock is reached on
/// the final frame without teleporting if its destination changes midway.
class _PlayerDockFlight extends StatefulWidget {
  const _PlayerDockFlight({
    required this.animation,
    required this.area,
    required this.entrance,
    required this.liveDock,
    required this.child,
  });

  final Animation<double> animation;
  final Rect area;
  final Rect? entrance;
  final Rect? Function(Size viewport)? liveDock;
  final Widget child;

  @override
  State<_PlayerDockFlight> createState() => _PlayerDockFlightState();
}

class _PlayerDockFlightState extends State<_PlayerDockFlight> {
  Rect? _frame;
  double? _previousOpen;
  bool _retargeted = false;

  @override
  void didUpdateWidget(covariant _PlayerDockFlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.area != widget.area) {
      _frame = null;
      _previousOpen = null;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    child: widget.child,
    builder: (context, child) {
      final open = widget.animation.value.clamp(0.0, 1.0);
      final previous = _previousOpen;
      final reverse =
          widget.animation.status == AnimationStatus.reverse ||
          previous != null && open < previous;
      final live = reverse ? widget.liveDock?.call(widget.area.size) : null;
      final dock = reverse && widget.liveDock != null ? live : widget.entrance;
      if (reverse) _retargeted = true;
      final area = widget.area;
      if (_retargeted && _frame != null && previous != null) {
        final endpoint = reverse ? dock ?? _frame! : area;
        final delta = reverse
            ? (previous - open) / (previous == 0 ? 1 : previous)
            : (open - previous) / (previous == 1 ? 1 : 1 - previous);
        _frame = Rect.lerp(_frame, endpoint, delta.clamp(0.0, 1.0));
      } else {
        _frame = Rect.lerp(
          dock ?? area.shift(Offset(0, area.height)),
          area,
          open,
        );
      }
      _previousOpen = open;
      final frame = _frame!;
      final radius =
          (dock?.height ?? KgNavigation.miniPlayerHeight) * 0.5 * (1 - open);
      return ClipRRect(
        key: const ValueKey('player-dock-return'),
        clipper: _PlayerSheetClip(frame, radius),
        child: ColoredBox(
          color: const Color(0xFF151518).withValues(
            alpha: const Interval(
              0.04,
              0.28,
              curve: Curves.easeOut,
            ).transform(open),
          ),
          child: Transform.translate(
            offset: Offset(0, frame.top),
            child: Opacity(
              opacity: const Interval(
                0.27,
                0.76,
                curve: Curves.easeOut,
              ).transform(open),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

Widget _plainPlayerSlide(Animation<double> animation, Widget child) =>
    SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(animation),
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => ClipRRect(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(26 * (1 - animation.value)),
          ),
          child: child,
        ),
      ),
    );

class _PlayerSheetClip extends CustomClipper<RRect> {
  const _PlayerSheetClip(this.rect, this.radius);
  final Rect rect;
  final double radius;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  bool shouldReclip(_PlayerSheetClip oldClipper) =>
      oldClipper.rect != rect || oldClipper.radius != radius;
}

/// Keep controls out of pointer and keyboard traversal as the outgoing pane
/// disappears; the separate grab handle stays catchable during entry/reversal.
class PlayerTransitionControls extends StatelessWidget {
  const PlayerTransitionControls({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final progress = ModalRoute.of(context)?.animation;
    if (progress == null || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final hidden = progress.value < 0.55;
        return ExcludeSemantics(
          excluding: hidden,
          child: ExcludeFocus(
            excluding: hidden,
            child: IgnorePointer(ignoring: hidden, child: child),
          ),
        );
      },
    );
  }
}

Widget? _buildPlayerDelegatedTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  bool allowSnapshotting,
  Widget? child,
) {
  if (child == null) return null;
  if (MediaQuery.disableAnimationsOf(context)) return child;
  final transitionChild = _SnapshotDuringTransition(
    animation: secondaryAnimation,
    child: child,
  );
  // Use a direction-independent reveal so cancellation/reversal doesn't
  // swap curves and make the underlying page pulse or disappear.
  final opacity = Tween(
    begin: 1.0,
    end: 0.0,
  ).chain(CurveTween(curve: Curves.easeInCubic)).animate(secondaryAnimation);
  return FadeTransition(opacity: opacity, child: transitionChild);
}

/// Freezes expensive route layers only while the short page transition runs.
///
/// This follows Flutter's Android zoom transition strategy: blur and complex
/// descendants are rasterized once in memory, animated as a texture, then
/// replaced by the live widget tree when the transition completes.
class _SnapshotDuringTransition extends StatefulWidget {
  const _SnapshotDuringTransition({
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  State<_SnapshotDuringTransition> createState() =>
      _SnapshotDuringTransitionState();
}

class _SnapshotDuringTransitionState extends State<_SnapshotDuringTransition> {
  late final SnapshotController _controller = SnapshotController(
    allowSnapshotting: _shouldSnapshot,
  );

  bool get _shouldSnapshot =>
      !kIsWeb && widget.animation.status == AnimationStatus.forward;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_handleStatus);
  }

  @override
  void didUpdateWidget(covariant _SnapshotDuringTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_handleStatus);
      widget.animation.addStatusListener(_handleStatus);
      _controller.allowSnapshotting = _shouldSnapshot;
    }
  }

  void _handleStatus(AnimationStatus status) {
    _controller.allowSnapshotting = _shouldSnapshot;
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
    controller: _controller,
    mode: SnapshotMode.permissive,
    autoresize: true,
    child: widget.child,
  );
}

class _DelegatedCustomTransitionPageRoute<T> extends PageRoute<T> {
  _DelegatedCustomTransitionPageRoute(this.page) : super(settings: page);

  final DelegatedCustomTransitionPage<T> page;

  @override
  bool get barrierDismissible => page.barrierDismissible;

  @override
  Color? get barrierColor => page.barrierColor;

  @override
  String? get barrierLabel => page.barrierLabel;

  @override
  Duration get transitionDuration => page.transitionDuration;

  @override
  Duration get reverseTransitionDuration => page.reverseTransitionDuration;

  @override
  bool get maintainState => page.maintainState;

  @override
  bool get fullscreenDialog => page.fullscreenDialog;

  @override
  bool get opaque => page.opaque;

  @override
  DelegatedTransitionBuilder get delegatedTransition =>
      page.delegatedTransitionsBuilder;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: page.child);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => page.transitionsBuilder(context, animation, secondaryAnimation, child);
}
