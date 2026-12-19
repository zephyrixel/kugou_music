import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

class PlayerTransitionPage<T> extends Page<T> {
  const PlayerTransitionPage({
    required this.child,
    super.key,
    this.reduceMotion = false,
    this.dockFrame,
    this.dockAnchor,
  });

  final Widget child;
  final bool reduceMotion;
  final Object? dockFrame;
  final PlayerDockAnchor? dockAnchor;

  @override
  Route<T> createRoute(BuildContext context) => _PlayerPageRoute<T>(this);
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

class _PlayerPageRoute<T> extends PageRoute<T> {
  _PlayerPageRoute(this._playerPage)
    : super(settings: _playerPage, allowSnapshotting: false);

  final PlayerTransitionPage<T> _playerPage;

  double _dragExtent = 1;
  double _dragStartProgress = 1;
  double _dragProgress = 1;
  bool _dragWithoutMotion = false;
  double _dismissVelocity = 0;
  bool _dragging = false;
  NavigatorState? _gestureNavigator;

  // The route, artwork and underlay see the same progress. Applying another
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
    child: Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: _playerPage.child,
    ),
  );

  Rect? _liveDock(Size viewport) => _playerPage.dockAnchor?.resolve(viewport);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    if (_playerPage.dockFrame == null && _playerPage.dockAnchor == null) {
      return _plainPlayerSlide(animation, child);
    }
    return LayoutBuilder(
      builder: (context, constraints) => _PlayerDockFlight(
        animation: animation,
        area: Offset.zero & constraints.biggest,
        entrance: PlayerDockFrame.resolve(
          _playerPage.dockFrame,
          constraints.biggest,
        ),
        liveDock: _playerPage.dockAnchor == null ? null : _liveDock,
        dockAnchor: _playerPage.dockAnchor,
        child: child,
      ),
    );
  }

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration =>
      _playerPage.reduceMotion ? Duration.zero : KgMotion.playerEnter;

  @override
  Duration get reverseTransitionDuration =>
      _playerPage.reduceMotion ? Duration.zero : KgMotion.slow;

  @override
  bool get maintainState => true;

  @override
  void dispose() {
    _stopGesture();
    super.dispose();
  }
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
    required this.dockAnchor,
    required this.child,
  });

  final Animation<double> animation;
  final Rect area;
  final Rect? entrance;
  final Rect? Function(Size viewport)? liveDock;
  final PlayerDockAnchor? dockAnchor;
  final Widget child;

  @override
  State<_PlayerDockFlight> createState() => _PlayerDockFlightState();
}

class _PlayerDockFlightState extends State<_PlayerDockFlight> {
  final _surface = GlobalKey();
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
        child: KeyedSubtree(
          key: _surface,
          child: Transform.translate(
            offset: Offset(0, frame.top),
            child: PlayerDockScene(
              viewport: area.size,
              frame: frame,
              dock: dock,
              open: open,
              anchor: widget.dockAnchor,
              surface: _surface,
              child: child!,
            ),
          ),
        ),
      );
    },
  );
}

/// The cover flies *inside* the player route, under its real controls. Only
/// the artwork reads the changing sheet geometry; chrome keeps its own subtree.
class PlayerDockScene extends InheritedWidget {
  const PlayerDockScene({
    super.key,
    required this.viewport,
    required this.frame,
    required this.dock,
    required this.open,
    required this.anchor,
    required this.surface,
    required super.child,
  });

  final Size viewport;
  final Rect frame;
  final Rect? dock;
  final double open;
  final PlayerDockAnchor? anchor;
  final GlobalKey surface;

  static PlayerDockScene? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayerDockScene>();

  static bool exists(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlayerDockScene>() != null;

  @override
  bool updateShouldNotify(PlayerDockScene oldWidget) =>
      viewport != oldWidget.viewport ||
      frame != oldWidget.frame ||
      dock != oldWidget.dock ||
      open != oldWidget.open ||
      anchor != oldWidget.anchor;
}

/// Fade individual surfaces instead of alpha-compositing the entire sheet and
/// the album image together. The image is a sibling, not a child of these fades.
class PlayerDockFade extends StatelessWidget {
  const PlayerDockFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!PlayerDockScene.exists(context)) return child;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null) return child;
    return FadeTransition(
      opacity: animation.drive(
        CurveTween(curve: const Interval(0.27, 0.76, curve: Curves.easeOut)),
      ),
      child: child,
    );
  }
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
