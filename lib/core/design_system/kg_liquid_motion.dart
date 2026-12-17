import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';

/// Keep pressure, illumination and recovery in one material response.
/// Listening to pointers does not compete with the child's tap/drag actions.
class KgLiquidResponse extends StatefulWidget {
  const KgLiquidResponse({
    super.key,
    required this.child,
    required this.radius,
  });

  final Widget child;
  final double radius;

  @override
  State<KgLiquidResponse> createState() => _KgLiquidResponseState();
}

class _KgLiquidResponseState extends State<KgLiquidResponse>
    with SingleTickerProviderStateMixin {
  late final _pressure = AnimationController.unbounded(vsync: this);
  final _touch = ValueNotifier<Offset?>(null);
  int? _activePointer;
  Offset _start = Offset.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _activePointer = null;
      _pressure.value = 0;
      _touch.value = null;
    }
  }

  @override
  void dispose() {
    _pressure.dispose();
    _touch.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _start = event.localPosition;
    _touch.value = _start;
    _pressure.animateTo(
      1,
      duration: const Duration(milliseconds: 85),
      curve: Curves.easeOutCubic,
    );
  }

  void _end(PointerEvent event) {
    if (_activePointer != event.pointer) return;
    _activePointer = null;
    _pressure.animateWith(
      kgLiquidSpring(_pressure.value, 0, _pressure.velocity.clamp(-5, 5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Listener(
      onPointerDown: _down,
      onPointerMove: (event) {
        if (event.pointer == _activePointer) _touch.value = event.localPosition;
      },
      onPointerUp: _end,
      onPointerCancel: _end,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressure, _touch]),
        child: widget.child,
        builder: (context, child) {
          final energy = _pressure.value.clamp(-0.10, 1.10);
          final contact = _touch.value;
          final drag = contact == null
              ? 0.0
              : (contact.dx - _start.dx).clamp(-34.0, 34.0);
          return Transform(
            key: const ValueKey('glass-gel-transform'),
            transformHitTests: false,
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(
                0,
                0,
                1 + 0.020 * energy + drag.abs() * 0.0004 * energy,
              )
              ..setEntry(1, 1, 1 - 0.040 * energy)
              ..setEntry(0, 1, drag * 0.0005 * energy),
            child: CustomPaint(
              foregroundPainter: _TouchLight(
                contact,
                energy.clamp(0, 1),
                widget.radius,
                dark,
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _TouchLight extends CustomPainter {
  const _TouchLight(this.center, this.energy, this.radius, this.dark);

  final Offset? center;
  final double energy;
  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final contact = center;
    if (contact == null || energy < 0.002 || size.isEmpty) return;
    final bounds = Offset.zero & size;
    final pill = RRect.fromRectAndRadius(
      bounds.deflate(1),
      Radius.circular(radius),
    );
    final reach =
        math.min(size.width, size.height * 3) * (0.48 + energy * 0.40);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        contact,
        reach,
        [
          Colors.white.withValues(alpha: (dark ? 0.26 : 0.52) * energy),
          Colors.white.withValues(alpha: (dark ? 0.085 : 0.14) * energy),
          Colors.transparent,
        ],
        const [0, 0.48, 1],
      );
    canvas.drawRRect(pill, paint);
    canvas.drawRRect(
      pill,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_TouchLight oldDelegate) =>
      center != oldDelegate.center ||
      energy != oldDelegate.energy ||
      radius != oldDelegate.radius ||
      dark != oldDelegate.dark;
}

/// A small underdamped return, used only for short material deformations.
/// Route motion uses a separate critically damped spring.
SpringSimulation kgLiquidSpring(double start, double end, double velocity) =>
    SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 610, ratio: 0.83),
      start,
      end,
      velocity,
      tolerance: const Tolerance(distance: 0.001, velocity: 0.012),
      snapToEnd: true,
    );

/// The selection capsule follows a horizontal swipe continuously. Releasing it
/// chooses one slot; canceling only restores the previously committed slot.
class KgLiquidSelection extends StatefulWidget {
  const KgLiquidSelection({
    super.key,
    required this.selectedIndex,
    required this.count,
    required this.onSelected,
    required this.fill,
    required this.child,
    this.active = true,
  });

  final int selectedIndex;
  final int count;
  final ValueChanged<int> onSelected;
  final Color fill;
  final Widget child;
  final bool active;

  @override
  State<KgLiquidSelection> createState() => _KgLiquidSelectionState();
}

class _KgLiquidSelectionState extends State<KgLiquidSelection>
    with TickerProviderStateMixin {
  late final _position = AnimationController.unbounded(
    value: widget.selectedIndex.toDouble(),
    vsync: this,
  );
  late final _lift = AnimationController.unbounded(vsync: this);
  late final _paintChanges = Listenable.merge([_position, _lift]);
  int? _settlingTo;
  int? _primaryPointer;
  double? _grabOffset;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _position.value = widget.selectedIndex.toDouble();
      _lift.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant KgLiquidSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active && oldWidget.active) {
      _primaryPointer = null;
      _grabOffset = null;
      _relax();
      _settle(widget.selectedIndex);
    } else if (_grabOffset == null &&
        widget.selectedIndex != oldWidget.selectedIndex) {
      // The drag release already launched this exact spring. Routing should
      // not restart it and discard momentum on the next rebuild.
      _settle(widget.selectedIndex, _position.velocity);
    }
  }

  void _settle(int target, [double velocity = 0]) {
    if (_reduced || _position.value == target && velocity.abs() < 0.012) {
      _position.value = target.toDouble();
    } else if (_settlingTo != target || !_position.isAnimating) {
      _position.animateWith(
        kgLiquidSpring(
          _position.value,
          target.toDouble(),
          velocity.clamp(-18, 18),
        ),
      );
    }
    _settlingTo = target;
  }

  void _relax() {
    if (!_reduced && (_lift.isAnimating || _lift.value != 0)) {
      _lift.animateWith(
        kgLiquidSpring(_lift.value, 0, _lift.velocity.clamp(-5, 5)),
      );
    }
  }

  void _cancelDrag() {
    if (_grabOffset == null) return;
    _grabOffset = null;
    _settle(widget.selectedIndex);
  }

  @override
  void dispose() {
    _position.dispose();
    _lift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final width = constraints.maxWidth;
      final slot = width / widget.count;
      double indexAt(double dx) => (rtl ? width - dx : dx) / slot - 0.5;
      double bounded(double x) => x.clamp(0.0, widget.count - 1.0);
      double destination(double dx) => bounded(indexAt(dx) - _grabOffset!);

      return Listener(
        onPointerDown: (event) {
          if (!widget.active || _primaryPointer != null) return;
          _primaryPointer = event.pointer;
          if (!_reduced) {
            _lift.animateTo(
              1,
              duration: const Duration(milliseconds: 85),
              curve: Curves.easeOutCubic,
            );
          }
        },
        onPointerUp: (event) {
          if (_primaryPointer != event.pointer) return;
          _primaryPointer = null;
          _relax();
        },
        onPointerCancel: (event) {
          if (_primaryPointer != event.pointer) return;
          _primaryPointer = null;
          // A cancelled accepted drag may still emit onHorizontalDragEnd.
          _cancelDrag();
          _relax();
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (details) {
            if (!widget.active) return;
            _position.stop();
            _settlingTo = null;
            _grabOffset =
                indexAt(details.localPosition.dx) - bounded(_position.value);
          },
          onHorizontalDragUpdate: (details) {
            if (_grabOffset != null && !_reduced) {
              _position.value = destination(details.localPosition.dx);
            }
          },
          onHorizontalDragEnd: (details) {
            if (_grabOffset == null) return;
            final to = destination(details.localPosition.dx).round();
            final velocity =
                (details.primaryVelocity ?? 0) / slot * (rtl ? -1 : 1);
            _grabOffset = null;
            _settle(to, velocity);
            widget.onSelected(to);
          },
          onHorizontalDragCancel: _cancelDrag,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: CustomPaint(
                  key: const ValueKey('glass-selection-paint'),
                  painter: _SelectionLens(
                    position: _position,
                    lift: _lift,
                    count: widget.count,
                    fill: widget.fill,
                    rtl: rtl,
                    repaint: _paintChanges,
                  ),
                ),
              ),
              widget.child,
            ],
          ),
        ),
      );
    },
  );
}

class _SelectionLens extends CustomPainter {
  _SelectionLens({
    required this.position,
    required this.lift,
    required this.count,
    required this.fill,
    required this.rtl,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Animation<double> position;
  final Animation<double> lift;
  final int count;
  final Color fill;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = size.width / count;
    final x = position.value.clamp(0.0, count - 1.0);
    final energy = lift.value.clamp(0.0, 1.05);
    final halfWidth = math.min(size.width / 2, unit * (0.5 + 0.12 * energy));
    final naturalCenter = (rtl ? count - x - 0.5 : x + 0.5) * unit;
    // Follow the outer wall at either edge without clipping an enlarged lens.
    final center = Offset(
      naturalCenter.clamp(halfWidth, size.width - halfWidth),
      size.height / 2,
    );
    final rect = Rect.fromCenter(
      center: center,
      width: 2 * halfWidth,
      height: size.height * (1 - 0.07 * energy),
    );
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    // The outer surface owns the backdrop; the lens contributes only a tint
    // and rim to it, rather than filtering already-filtered glass.
    canvas.drawRRect(
      shape,
      Paint()..color = fill.withValues(alpha: fill.a * (1 - 0.30 * energy)),
    );
    if (energy > 0) {
      canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
            Colors.white.withValues(alpha: 0.57 * energy),
            Colors.white.withValues(alpha: 0.11 * energy),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_SelectionLens oldDelegate) =>
      position != oldDelegate.position ||
      lift != oldDelegate.lift ||
      count != oldDelegate.count ||
      fill != oldDelegate.fill ||
      rtl != oldDelegate.rtl;
}
