import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Layout for the bottom chrome in screen coordinates, not safe-area-relative
/// coordinates. Both shell layers use viewPadding so an ancestor consuming
/// padding cannot shift one of the two surfaces independently.
class DockLayout {
  DockLayout(BuildContext context, {required this.wide, required this.hasTabs})
    : height = KgNavigation.contentHeightOf(context) + 8,
      _safe = MediaQuery.viewPaddingOf(context);

  final double height;
  final bool wide;
  final bool hasTabs;
  final EdgeInsets _safe;

  EdgeInsets get margins => EdgeInsets.fromLTRB(
    wide ? _safe.left + 16 : math.max(_safe.left, KgNavigation.dockInset),
    0,
    wide ? _safe.right + 16 : math.max(_safe.right, KgNavigation.dockInset),
    hasTabs
        ? math.max(_safe.bottom, KgNavigation.bottomGap) +
              KgNavigation.bottomGap
        : _safe.bottom + 12,
  );

  double playerLift(double density) =>
      hasTabs ? (height + KgNavigation.barToPlayerGap) * (1 - density) : 0;
}
