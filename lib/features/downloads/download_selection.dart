import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// The row remains the large, keyboard-operable target; this marker is paint.
class DownloadSelection extends StatelessWidget {
  const DownloadSelection({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return ExcludeSemantics(
      child: Icon(
        selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: selected ? colors.accent : colors.textMuted,
        size: 24,
      ),
    );
  }
}
