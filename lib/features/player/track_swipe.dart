import 'dart:async';

import 'package:flutter/material.dart';

/// A track-title swipe is distinct from the vertical player dismissal and
/// seek gestures. Buttons remain available for keyboard and screen readers.
class TrackSwipe extends StatefulWidget {
  const TrackSwipe({
    super.key,
    required this.onPrevious,
    required this.onNext,
    required this.child,
  });

  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final Widget child;

  @override
  State<TrackSwipe> createState() => _TrackSwipeState();
}

class _TrackSwipeState extends State<TrackSwipe> {
  double _travel = 0;
  bool _cancelled = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerCancel: (_) => _cancelled = true,
    child: GestureDetector(
      onHorizontalDragStart: (_) {
        _travel = 0;
        _cancelled = false;
      },
      onHorizontalDragUpdate: (details) => _travel += details.delta.dx,
      onHorizontalDragEnd: (details) {
        if (_cancelled) return;
        final velocity = details.primaryVelocity ?? 0;
        if (_travel.abs() < 24 && velocity.abs() < 420) return;
        final direction = _travel.abs() >= 24 ? _travel : velocity;
        final forward = Directionality.of(context) == TextDirection.ltr
            ? direction < 0
            : direction > 0;
        unawaited(forward ? widget.onNext() : widget.onPrevious());
      },
      child: widget.child,
    ),
  );
}
