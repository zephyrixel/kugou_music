import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:kgmusic/core/design_system/kg_tab_lens.dart';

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
    this.optics = true,
    this.opticalSource,
    this.accentInk,
    this.visibility = 1,
    this.trackWidth,
    this.inset = 0,
  }) : assert(count > 0);

  final int selectedIndex;
  final int count;
  final ValueChanged<int> onSelected;
  final Color fill;
  final Widget child;
  final bool active;
  final bool optics;
  final GlobalKey? opticalSource;

  /// Paint-only ink for the non-refracting lens. The widget must match the
  /// layout of the interactive labels in the padded track.
  final ({Color color, Widget child})? accentInk;
  final double visibility;
  final double? trackWidth;
  final double inset;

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
  late final _flow = AnimationController.unbounded(vsync: this);
  late final _paintChanges = Listenable.merge([_position, _lift, _flow]);
  int? _settlingTo;
  int? _primaryPointer;
  double? _grabOffset;
  Duration? _lastMove;
  bool _reduced = false;
  bool _captureQueued = false;
  int _labelRevision = 0;
  ({ui.Image image, Size size, int revision})? _labels;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A text-scale change rasterizes different glyphs even at a fixed width.
    MediaQuery.textScalerOf(context);
    _reduced = MediaQuery.disableAnimationsOf(context);
    _invalidateLabels();
    if (_reduced) {
      _position.value = widget.selectedIndex.toDouble();
      _lift.value = 0;
      _flow.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant KgLiquidSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.optics != oldWidget.optics ||
        widget.trackWidth != oldWidget.trackWidth ||
        widget.opticalSource != oldWidget.opticalSource ||
        widget.active != oldWidget.active ||
        widget.selectedIndex != oldWidget.selectedIndex) {
      _invalidateLabels();
    }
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

  void _invalidateLabels() {
    _labelRevision++;
    _captureLabels();
  }

  void _captureLabels() {
    if (!widget.active ||
        !widget.optics ||
        _reduced ||
        _captureQueued ||
        widget.opticalSource == null ||
        !ui.ImageFilter.isShaderFilterSupported) {
      return;
    }
    _captureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final boundary = widget.opticalSource?.currentContext?.findRenderObject();
      final revision = _labelRevision;
      try {
        if (boundary is! RenderRepaintBoundary ||
            !boundary.hasSize ||
            boundary.size.isEmpty ||
            !widget.optics) {
          return;
        }
        // A tab that is offstage while the dock is compact is not painted.
        var painted = true;
        assert(() {
          painted = !boundary.debugNeedsPaint;
          return true;
        }());
        if (!painted) return;
        final size = boundary.size;
        final image = await boundary.toImage(pixelRatio: 2);
        if (!mounted || revision != _labelRevision) {
          image.dispose();
          return;
        }
        final previous = _labels?.image;
        setState(
          () => _labels = (image: image, size: size, revision: revision),
        );
        if (previous != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => previous.dispose(),
          );
        }
      } catch (error) {
        debugPrint('KGMusic: tab labels unavailable for refraction ($error)');
      } finally {
        _captureQueued = false;
        if (mounted && revision != _labelRevision) _captureLabels();
      }
    });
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

  void _respondToDrag(DragUpdateDetails details, double slot) {
    final stamp = details.sourceTimeStamp;
    final previous = _lastMove;
    _lastMove = stamp;
    if (stamp == null || previous == null || stamp <= previous) return;
    final seconds =
        (stamp - previous).inMicroseconds / Duration.microsecondsPerSecond;
    final speed = (details.delta.dx / (slot * seconds * 12)).clamp(-1.0, 1.0);
    // A velocity impulse steers a separate elastic material response. Never
    // replace its current value on direction changes or while the finger holds.
    _flow.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: 510,
          ratio: 0.62,
        ),
        _flow.value,
        0,
        (speed - _flow.value) * 39,
        tolerance: const Tolerance(distance: 0.001, velocity: 0.012),
        snapToEnd: true,
      ),
    );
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
    _flow.dispose();
    _labels?.image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final width = constraints.maxWidth;
      final inset = widget.inset;
      final trackWidth = math.max(
        1.0,
        (widget.trackWidth ?? width) - 2 * inset,
      );
      final slot = trackWidth / widget.count;
      double indexAt(double dx) =>
          (rtl ? trackWidth - (dx - inset) : dx - inset) / slot - 0.5;
      double bounded(double x) => x.clamp(0.0, widget.count - 1.0);
      double destination(double dx) => bounded(indexAt(dx) - _grabOffset!);

      return Listener(
        onPointerDown: (event) {
          if (!widget.active || _primaryPointer != null) return;
          _primaryPointer = event.pointer;
          if (!_reduced) {
            _captureLabels();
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
            _lastMove = details.sourceTimeStamp;
            _grabOffset =
                indexAt(details.localPosition.dx) - bounded(_position.value);
          },
          onHorizontalDragUpdate: (details) {
            if (_grabOffset != null && !_reduced) {
              _position.value = destination(details.localPosition.dx);
              _respondToDrag(details, slot);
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
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              widget.child,
              AnimatedBuilder(
                animation: _paintChanges,
                builder: (context, _) {
                  final visible = widget.visibility.clamp(0.0, 1.0);
                  if (visible == 0 || width <= 2 * inset) {
                    return const SizedBox.shrink();
                  }
                  final lift = _lift.value.clamp(0.0, 1.0) * visible;
                  final flow = _flow.value.clamp(-0.65, 0.65) * lift;
                  final x = bounded(_position.value);
                  final center =
                      inset + (rtl ? widget.count - x - 0.5 : x + 0.5) * slot;
                  final height = math.max(
                    0.0,
                    constraints.maxHeight - 2 * inset,
                  );
                  final halfWidth = math.min(
                    (width - 2 * inset) / 2 + 3 * lift,
                    slot * (0.5 + 0.12 * lift + 0.13 * flow),
                  );
                  final wall = inset - 3 * lift;
                  final lens = Rect.fromCenter(
                    center: Offset(
                      (center + 3 * flow).clamp(
                        wall + halfWidth,
                        width - wall - halfWidth,
                      ),
                      constraints.maxHeight / 2,
                    ),
                    width: 2 * halfWidth,
                    height: height * (1 + 0.30 * lift),
                  );
                  final labels = _labels;
                  final labelSize = Size(trackWidth, height);
                  return Positioned.fromRect(
                    rect: lens,
                    child: IgnorePointer(
                      child: KgTabLens(
                        key: const ValueKey('tab-lens-face'),
                        lift: lift,
                        fill: widget.fill.withValues(
                          alpha: widget.fill.a * visible,
                        ),
                        optics: widget.optics,
                        labels:
                            labels != null &&
                                labels.revision == _labelRevision &&
                                labels.size == labelSize
                            ? labels.image
                            : null,
                        labelSize: labelSize,
                        labelOrigin: lens.topLeft - Offset(inset, inset),
                        accentInk: widget.accentInk,
                        visibility: visible,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
