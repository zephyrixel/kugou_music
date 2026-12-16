import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Keep native desktop wheel/trackpad behavior. Compact Android and iOS
/// lists get an elastic boundary without Android's separate stretch effect.
class KgScrollBehavior extends MaterialScrollBehavior {
  const KgScrollBehavior();

  bool get _touch => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => _touch
      ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
      : super.getScrollPhysics(context);

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => _touch ? child : super.buildOverscrollIndicator(context, child, details);
}
