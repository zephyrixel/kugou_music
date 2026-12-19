import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// Adapts KG's typed choices to the library's integer segment index.
class KgChoiceTabs<T> extends StatelessWidget {
  const KgChoiceTabs({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.pill = false,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    final entries = options.entries.toList(growable: false);
    if (entries.length == 1) return Text(entries.single.value);
    final selected = entries.indexWhere((entry) => entry.key == value);
    final height = math.max(
      48.0,
      MediaQuery.textScalerOf(context).scale(14) * 1.4 + 16,
    );
    final width = math.max(144.0, MediaQuery.textScalerOf(context).scale(80));
    return SizedBox(
      width: width,
      child: glass.GlassSegmentedControl(
        segments: [
          for (final entry in entries) glass.GlassSegment(label: entry.value),
        ],
        selectedIndex: selected < 0 ? 0 : selected,
        onSegmentSelected: (index) {
          final next = entries[index].key;
          if (next != value) onChanged(next);
        },
        height: height,
        borderRadius: pill ? KgRadii.pill : KgRadii.small,
      ),
    );
  }
}
