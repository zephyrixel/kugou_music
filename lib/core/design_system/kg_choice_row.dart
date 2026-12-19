import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// Choice label and details inside the library button used in the picker.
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
