import 'dart:async';

import 'package:flutter/widgets.dart';

/// Filters business commits, without participating in the slider's gestures.
///
/// Flutter sends both up and cancel to onEnd after a drag has been accepted.
/// The raw event reaches this ancestor before the gesture callbacks; only a
/// native pointer cancellation suppresses the commit. Keyboard and semantics
/// activation need no pointer event and keep working.
Widget kgGuardSliderCommit({
  required ValueChanged<double>? onChangeEnd,
  required Widget Function(ValueChanged<double>?) builder,
  VoidCallback? onCancel,
}) {
  if (onChangeEnd == null) return builder(null);

  var cancelling = false;
  return Listener(
    onPointerUp: (_) => cancelling = false,
    onPointerPanZoomEnd: (_) => cancelling = false,
    onPointerCancel: (_) {
      cancelling = true;
      scheduleMicrotask(() => cancelling = false);
    },
    child: builder((value) {
      if (cancelling) {
        onCancel?.call();
      } else {
        onChangeEnd(value);
      }
    }),
  );
}
