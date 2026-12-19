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
    this.child = const SizedBox.expand(),
    this.trayBuilder,
    this.active = true,
    this.optics = true,
    this.labels,
    this.foreground,
    this.solid = false,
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

  /// Paint-only pressed tray, using the same spring as the lens. The
  /// interactive track and its hit/focus layout never follow these bounds.
  final Widget Function(BuildContext context, double lift)? trayBuilder;
  final bool active;
  final bool optics;

  /// Interactive labels, composited outside the lens over the clean tray.
  final Widget? labels;

  /// Non-interactive decoration above both the lens and the label mask.
  final Widget? foreground;
  final bool solid;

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
  late final _position = ValueNotifier<double>(widget.selectedIndex.toDouble());
  late final _motion = createTicker(_step);
  late final _lift = AnimationController.unbounded(vsync: this);
  late final _paintChanges = Listenable.merge([_position, _lift]);
  late double _target = _position.value;
  Duration _positionTime = Duration.zero;
  double _velocity = 0;
  bool _following = false;
  _TabContact? _contact;
  bool _reduced = false;
  final _labelSource = GlobalKey();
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
      _settle(widget.selectedIndex);
      _lift.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant KgLiquidSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.optics != oldWidget.optics ||
        widget.trackWidth != oldWidget.trackWidth ||
        widget.labels?.key != oldWidget.labels?.key ||
        widget.active != oldWidget.active ||
        widget.selectedIndex != oldWidget.selectedIndex) {
      _invalidateLabels();
    }
    if (!widget.active && oldWidget.active) {
      _contact = null;
      _relax();
      _settle(widget.selectedIndex);
    } else if (widget.selectedIndex != oldWidget.selectedIndex) {
      if (_contact != null) {
        _contact = null;
        _relax();
      }
      // The drag release already launched this exact spring. Routing should
      // not restart it and discard momentum on the next rebuild.
      _settle(widget.selectedIndex);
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
        widget.labels == null ||
        !ui.ImageFilter.isShaderFilterSupported) {
      return;
    }
    _captureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final boundary = _labelSource.currentContext?.findRenderObject();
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

  void _settle(int target) => _setTarget(target.toDouble(), following: false);

  void _setTarget(double target, {required bool following}) {
    _target = target;
    _following = following;
    if (_reduced) {
      _motion.stop();
      _velocity = 0;
      _position.value = target;
    } else if (!_motion.isActive &&
        ((_position.value - target).abs() > 0.001 || _velocity.abs() > 0.01)) {
      _positionTime = Duration.zero;
      _motion.start();
    }
  }

  void _step(Duration elapsed) {
    final dt =
        (elapsed - _positionTime).inMicroseconds /
        Duration.microsecondsPerSecond;
    _positionTime = elapsed;
    if (dt <= 0) return;
    // Exact critically damped step. Pointer updates only change the target;
    // no restart of the ticker or loss of position/velocity on direction flips.
    final rate = _following ? 34.0 : 25.0;
    final distance = _position.value - _target;
    final impulse = _velocity + rate * distance;
    final decay = math.exp(-rate * dt);
    final nextDistance = (distance + impulse * dt) * decay;
    _velocity = (_velocity - rate * impulse * dt) * decay;
    if (nextDistance.abs() < 0.001 && _velocity.abs() < 0.012) {
      _motion.stop();
      _velocity = 0;
      _position.value = _target;
    } else {
      _position.value = _target + nextDistance;
    }
  }

  void _relax() {
    if (!_reduced && (_lift.isAnimating || _lift.value != 0)) {
      _lift.animateWith(
        kgLiquidSpring(_lift.value, 0, _lift.velocity.clamp(-5, 5)),
      );
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    _position.dispose();
    _lift.dispose();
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
      final trackLeft = rtl ? width - inset - trackWidth : inset;
      final labelSize = Size(
        trackWidth,
        math.max(0.0, constraints.maxHeight - 2 * inset),
      );
      double indexAt(double dx) =>
          (rtl ? trackWidth - (dx - trackLeft) : dx - trackLeft) / slot - 0.5;
      double bounded(double x) => x.clamp(0.0, widget.count - 1.0);
      final hitRegion = Rect.fromLTRB(
        math.max(0.0, trackLeft),
        0,
        math.min(width, trackLeft + trackWidth),
        constraints.maxHeight,
      );

      void finish(PointerEvent event, {required bool cancelled}) {
        final contact = _contact;
        if (contact == null || contact.pointer != event.pointer) return;
        _contact = null;
        _relax();
        final up = event.localPosition;
        if (cancelled || contact.rejected || !hitRegion.contains(up)) {
          _settle(widget.selectedIndex);
          return;
        }
        final tab = bounded(indexAt(up.dx)).round();
        _settle(tab);
        if (!contact.dragging || tab != widget.selectedIndex) {
          widget.onSelected(tab);
        }
      }

      return Listener(
        behavior: widget.active
            ? HitTestBehavior.opaque
            : HitTestBehavior.deferToChild,
        onPointerDown: (event) {
          if (!widget.active ||
              _contact != null ||
              event.buttons != kPrimaryButton ||
              !hitRegion.contains(event.localPosition)) {
            return;
          }
          final index = indexAt(event.localPosition.dx);
          final offset = index - _position.value;
          final caught = offset.abs() <= 0.5;
          _contact = _TabContact(event, caught ? offset : 0.0);
          if (!_reduced) {
            if (caught && _motion.isActive) {
              _setTarget(_position.value, following: true);
            }
            _captureLabels();
            _lift.animateTo(
              1,
              duration: const Duration(milliseconds: 85),
              curve: Curves.easeOutCubic,
            );
          }
        },
        onPointerMove: (event) {
          final contact = _contact;
          if (contact == null ||
              contact.rejected ||
              contact.pointer != event.pointer) {
            return;
          }
          if (!contact.dragging) {
            final travel = event.localPosition - contact.start;
            final threshold = event.kind == PointerDeviceKind.mouse
                ? 4.0
                : 12.0;
            if (travel.distance < threshold) return;
            if (travel.dx.abs() < travel.dy.abs()) {
              contact.rejected = true;
              _relax();
              return;
            }
            contact.dragging = true;
            if (!_reduced) {
              _lift.animateWith(
                kgLiquidSpring(_lift.value, 1.28, _lift.velocity.clamp(-5, 5)),
              );
            }
          }
          if (!_reduced) {
            _setTarget(
              bounded(indexAt(event.localPosition.dx) - contact.grab),
              following: true,
            );
          }
        },
        onPointerUp: (event) => finish(event, cancelled: false),
        onPointerCancel: (event) => finish(event, cancelled: true),
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            if (widget.trayBuilder case final builder?)
              AnimatedBuilder(
                animation: _lift,
                builder: (context, _) {
                  final lift = widget.active && !_reduced
                      ? _lift.value.clamp(0.0, 1.24) * widget.visibility
                      : 0.0;
                  return Positioned(
                    left: -4 * lift,
                    right: -4 * lift,
                    top: -1.5 * lift,
                    bottom: -1.5 * lift,
                    child: IgnorePointer(child: builder(context, lift)),
                  );
                },
              )
            else
              widget.child,
            AnimatedBuilder(
              animation: _paintChanges,
              child: widget.labels == null
                  ? null
                  : IgnorePointer(
                      ignoring: !widget.active,
                      child: ExcludeSemantics(
                        excluding: !widget.active,
                        child: ExcludeFocus(
                          excluding: !widget.active,
                          child: RepaintBoundary(
                            key: _labelSource,
                            child: widget.labels,
                          ),
                        ),
                      ),
                    ),
              builder: (context, labelRow) {
                final visible = widget.visibility.clamp(0.0, 1.0);
                if (visible == 0 || width <= 2 * inset) {
                  return const SizedBox.shrink();
                }
                final lift = _lift.value.clamp(0.0, 1.0) * visible;
                final elevated = (_lift.value - 1.0).clamp(0.0, 0.34);
                final rise = 12 * elevated * visible;
                final motion = _velocity / (rtl ? -13 : 13);
                final flow = motion.clamp(-0.65, 0.65) * lift;
                final x = bounded(_position.value);
                final center =
                    trackLeft + (rtl ? widget.count - x - 0.5 : x + 0.5) * slot;
                final height = labelSize.height;
                final halfWidth = math.min(
                  (width - 2 * inset) / 2 + 3 * lift,
                  slot * (0.5 + 0.12 * lift + 0.10 * flow.abs()),
                );
                final wall = inset - 3 * lift;
                final lens = Rect.fromCenter(
                  center: Offset(
                    (center + 3 * flow).clamp(
                      wall + halfWidth,
                      width - wall - halfWidth,
                    ),
                    constraints.maxHeight / 2 - rise,
                  ),
                  width: 2 * halfWidth,
                  height: height * (1 + 0.30 * lift),
                );
                final labels = _labels;
                final mask = RRect.fromRectAndRadius(lens, kgTabCapsuleRadius);
                return Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fromRect(
                      rect: lens,
                      child: IgnorePointer(
                        child: KgTabLens(
                          key: const ValueKey('tab-lens-face'),
                          lift: lift,
                          fill: widget.fill,
                          solid: widget.solid,
                          optics: widget.optics && !_reduced,
                          labels:
                              labels != null &&
                                  labels.revision == _labelRevision &&
                                  labels.size == labelSize
                              ? labels.image
                              : null,
                          labelSize: labelSize,
                          labelOrigin: lens.topLeft - Offset(trackLeft, inset),
                          accentInk: widget.accentInk,
                          visibility: visible,
                        ),
                      ),
                    ),
                    if (labelRow != null)
                      KgOutsideTabLens(
                        lens: mask,
                        child: Opacity(
                          opacity: visible,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: trackLeft,
                                top: inset,
                                width: labelSize.width,
                                height: labelSize.height,
                                child: labelRow,
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.active && widget.foreground != null)
                      Positioned(
                        left: trackLeft,
                        top: inset,
                        width: labelSize.width,
                        height: labelSize.height,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: Opacity(
                              opacity: visible,
                              child: widget.foreground,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

class _TabContact {
  _TabContact(PointerDownEvent event, this.grab)
    : pointer = event.pointer,
      start = event.localPosition;

  final int pointer;
  final Offset start;
  final double grab;
  bool dragging = false;
  bool rejected = false;
}
