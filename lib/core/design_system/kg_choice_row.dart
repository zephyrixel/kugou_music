import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// Choice content shared by an anchored menu and an inset picker sheet.
/// The containing route still owns focus, hit-testing and selection actions.
class KgChoiceRow extends StatelessWidget {
  const KgChoiceRow({
    super.key,
    required this.label,
    required this.titleStyle,
    this.detail,
    this.selected,
    this.icon,
  });

  final String label;
  final TextStyle titleStyle;
  final String? detail;
  final bool? selected;
  final IconData? icon;

  static const _horizontal = 14.0;
  static const _vertical = 8.0;
  static const _leadingWidth = 29.0;
  static const _markWidth = 24.0;
  static const _detailGap = 2.0;

  static TextStyle _detailStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.3);

  /// A popup needs this before it can animate its surface to the destination.
  static double heightFor(
    BuildContext context, {
    required double width,
    required String label,
    required TextStyle titleStyle,
    String? detail,
    required bool hasMark,
    required bool hasIcon,
  }) {
    final available = math.max(
      1.0,
      width -
          2 * _horizontal -
          (hasIcon ? _leadingWidth : 0) -
          (hasMark ? _markWidth : 0),
    );
    double textHeight(String content, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: content, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: available);
      final result = painter.height;
      painter.dispose();
      return result;
    }

    final detailHeight = detail == null
        ? 0.0
        : _detailGap + textHeight(detail, _detailStyle(context));
    return math.max(
      48.0,
      2 * _vertical + textHeight(label, titleStyle) + detailHeight,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final accent = MediaQuery.highContrastOf(context)
        ? colors.accentHighContrast
        : colors.accent;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontal,
          vertical: _vertical,
        ),
        child: Row(
          children: [
            if (icon case final leading?)
              SizedBox(
                width: _leadingWidth,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Icon(leading, color: titleStyle.color, size: 19),
                ),
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: titleStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (detail case final text?) ...[
                    const SizedBox(height: _detailGap),
                    Text(
                      text,
                      style: _detailStyle(context).copyWith(
                        color: titleStyle.color == colors.disabled
                            ? colors.disabled
                            : colors.textMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (selected != null)
              SizedBox(
                width: _markWidth,
                child: selected!
                    ? ExcludeSemantics(
                        child: Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: accent,
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
