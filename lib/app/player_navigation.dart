import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Both player entry points use the router as their source of truth.
///
/// A push Future represents the page's result, not a navigation-in-progress
/// flag: go()/branch restoration can remove the page without completing it.
/// The information provider records a push synchronously, before the delegate
/// commits it. After commit the delegate knows the actual top page (the URL
/// alone does not include imperative routes).
void openPlayer(GoRouter router, {BuildContext? dockContext}) {
  final delegate = router.routerDelegate;
  if (delegate.currentConfiguration.isNotEmpty &&
      delegate.state.matchedLocation == '/player') {
    return;
  }
  final request = router.routeInformationProvider.value;
  if (request.state is RouteInformationState && request.uri.path == '/player') {
    return;
  }
  unawaited(
    router.push<void>('/player', extra: PlayerDockFrame.capture(dockContext)),
  );
}

/// Geometry only, in logical screen coordinates. Extra contains just numbers so
/// GoRouter can serialize it; a restored route without a matching viewport
/// deliberately falls back to a plain slide.
abstract final class PlayerDockFrame {
  static List<double>? capture(BuildContext? context) {
    if (context == null) return null;
    final box = context.findRenderObject();
    final overlay = _overlayOf(context);
    if (box is! RenderBox || !box.attached || !box.hasSize || overlay == null) {
      return null;
    }
    final position = box.localToGlobal(Offset.zero, ancestor: overlay);
    final viewport = overlay.size;
    final values = [
      position.dx,
      position.dy,
      box.size.width,
      box.size.height,
      viewport.width,
      viewport.height,
    ];
    return resolve(values, viewport) == null ? null : values;
  }

  static RenderBox? _overlayOf(BuildContext context) {
    final render = Navigator.maybeOf(
      context,
      rootNavigator: true,
    )?.overlay?.context.findRenderObject();
    return render is RenderBox && render.attached && render.hasSize
        ? render
        : null;
  }

  static Size viewportOf(BuildContext context) =>
      _overlayOf(context)?.size ?? MediaQuery.sizeOf(context);

  static Rect? resolve(Object? extra, Size viewport) {
    if (extra is! List || extra.length != 6) return null;
    if (extra.any((value) => value is! num || !value.isFinite)) return null;
    final n = extra.cast<num>().map((value) => value.toDouble()).toList();
    if (viewport != Size(n[4], n[5])) return null;
    final rect = Rect.fromLTWH(n[0], n[1], n[2], n[3]);
    if (rect.isEmpty ||
        rect.left < 0 ||
        rect.top < viewport.height * 0.5 ||
        rect.right > viewport.width ||
        rect.bottom > viewport.height) {
      return null;
    }
    return rect;
  }
}

/// Last completed layout of the current mini-player. The shell measures the
/// anchor after layout; the player route only reads, even if it reverses
/// during an entrance before its underlay has laid out the next frame.
class PlayerDockAnchor {
  final key = GlobalKey();
  List<double>? _frame;

  void measure() => _frame = PlayerDockFrame.capture(key.currentContext);

  void clear() => _frame = null;

  Rect? resolve(Size viewport) => PlayerDockFrame.resolve(_frame, viewport);
}
