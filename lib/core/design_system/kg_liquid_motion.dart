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
  });

  final int selectedIndex;
  final int count;
  final ValueChanged<int> onSelected;
  final Color fill;
  final Widget child;

  @override
  State<KgLiquidSelection> createState() => _KgLiquidSelectionState();
}

class _KgLiquidSelectionState extends State<KgLiquidSelection>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController.unbounded(
    value: widget.selectedIndex.toDouble(),
    vsync: this,
  );
  bool _dragging = false;
  bool _reduced = false;
  bool _pointerCanceled = false;
  int? _primaryPointer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _position.value = widget.selectedIndex.toDouble();
  }

  @override
  void didUpdateWidget(covariant KgLiquidSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && widget.selectedIndex != oldWidget.selectedIndex) {
      _settle(widget.selectedIndex, _position.velocity);
    }
  }

  void _settle(int target, double velocity) {
    if (_reduced) {
      _position.value = target.toDouble();
    } else {
      _position.animateWith(
        kgLiquidSpring(
          _position.value,
          target.toDouble(),
          velocity.clamp(-18, 18),
        ),
      );
    }
  }

  void _cancelDrag() {
    if (!_dragging) return;
    setState(() => _dragging = false);
    _settle(widget.selectedIndex, 0);
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final width = constraints.maxWidth;
      final slot = width / widget.count;
      double indexOf(double dx) =>
          ((rtl ? width - dx : dx) / slot - 0.5).clamp(0.0, widget.count - 1.0);
      void update(double x) {
        if (!_reduced) _position.value = indexOf(x);
      }

      return Listener(
        onPointerDown: (event) {
          if (_primaryPointer != null) return;
          _primaryPointer = event.pointer;
          _pointerCanceled = false;
        },
        onPointerUp: (event) {
          if (_primaryPointer == event.pointer) _primaryPointer = null;
        },
        onPointerCancel: (event) {
          if (_primaryPointer != event.pointer) return;
          _primaryPointer = null;
          // Flutter's drag recognizer also emits DragEnd for an accepted cancel.
          _pointerCanceled = true;
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (details) {
            _position.stop();
            setState(() => _dragging = true);
            update(details.localPosition.dx);
          },
          onHorizontalDragUpdate: (details) => update(details.localPosition.dx),
          onHorizontalDragEnd: (details) {
            if (_pointerCanceled) {
              _cancelDrag();
              return;
            }
            final x = details.localPosition.dx;
            final to = indexOf(x).round();
            final velocity =
                (details.primaryVelocity ?? 0) / slot * (rtl ? -1 : 1);
            setState(() => _dragging = false);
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
                    _position,
                    widget.selectedIndex,
                    widget.count,
                    widget.fill,
                    _dragging && !_reduced,
                    rtl,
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
  _SelectionLens(
    this.position,
    this.target,
    this.count,
    this.fill,
    this.dragging,
    this.rtl,
  ) : super(repaint: position);

  final AnimationController position;
  final int target;
  final int count;
  final Color fill;
  final bool dragging;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / count;
    final x = position.value.clamp(0.0, count - 1.0);
    final travel = (x - target).abs();
    final extension =
        (travel * 0.08 + position.velocity.abs() * 0.010).clamp(0.0, 0.25) +
        (dragging ? 0.12 : 0);
    final center = Offset(
      (rtl ? count - x - 0.5 : x + 0.5) * unit,
      size.height / 2,
    );
    final rect = Rect.fromCenter(
      center: center,
      width: unit * (1 + extension),
      height: size.height * (1 - extension * 0.28),
    );
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    canvas.drawRRect(shape, Paint()..color = fill);
    if (extension > 0.005) {
      canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
            Colors.white.withValues(alpha: 0.32 + extension * 0.7),
            Colors.white.withValues(alpha: 0.05),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_SelectionLens oldDelegate) =>
      position != oldDelegate.position ||
      target != oldDelegate.target ||
      count != oldDelegate.count ||
      fill != oldDelegate.fill ||
      dragging != oldDelegate.dragging ||
      rtl != oldDelegate.rtl;
}
