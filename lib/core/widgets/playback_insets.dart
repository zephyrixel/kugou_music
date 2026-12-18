import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Space obscured by the floating player, excluding the system safe area and
/// navigation bar (which their respective layouts already consume).
class PlaybackInsets extends InheritedWidget {
  const PlaybackInsets({
    super.key,
    required this.bottom,
    this.keyboardVisible = false,
    this.keyboardInset = 0,
    this.keyboardChromeVisibility,
    this.navigationDensity = 0,
    this.minimizingNavigation = false,
    this.onMinimizeNavigation,
    required super.child,
  });

  final double bottom;
  final bool keyboardVisible;
  final double keyboardInset;

  /// Null means use ordinary shell chrome behavior; Search mobile instead
  /// follows the native IME's inset with a retained chrome transition.
  final double? keyboardChromeVisibility;
  final double navigationDensity;
  final bool minimizingNavigation;
  final ValueChanged<bool>? onMinimizeNavigation;

  static PlaybackInsets? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlaybackInsets>();

  static double bottomOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlaybackInsets>()?.bottom ?? 0;

  static double keyboardInsetOf(BuildContext context) =>
      maybeOf(context)?.keyboardInset ??
      MediaQuery.viewInsetsOf(context).bottom;

  static bool mobileSearchHandoffOf(BuildContext context) =>
      switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.android => true,
        _ => false,
      };

  static double searchKeyboardProgress(BuildContext context, double inset) {
    if (inset <= 0) return 0;
    if (MediaQuery.disableAnimationsOf(context)) return 1;
    final range = (MediaQuery.sizeOf(context).height * 0.22).clamp(72, 144);
    return (inset / range).clamp(0, 1);
  }

  /// The playback shell has already consumed the keyboard's layout inset.
  static bool keyboardVisibleOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PlaybackInsets>()
          ?.keyboardVisible ??
      MediaQuery.viewInsetsOf(context).bottom > 0;

  /// Use at the end of scrollable content, never around the entire viewport.
  static double scrollPadding(BuildContext context, {double extra = 24}) =>
      bottomOf(context) + MediaQuery.paddingOf(context).bottom + extra;

  @override
  bool updateShouldNotify(PlaybackInsets oldWidget) =>
      bottom != oldWidget.bottom ||
      keyboardVisible != oldWidget.keyboardVisible ||
      keyboardInset != oldWidget.keyboardInset ||
      keyboardChromeVisibility != oldWidget.keyboardChromeVisibility ||
      navigationDensity != oldWidget.navigationDensity ||
      minimizingNavigation != oldWidget.minimizingNavigation ||
      (onMinimizeNavigation == null) !=
          (oldWidget.onMinimizeNavigation == null);
}
