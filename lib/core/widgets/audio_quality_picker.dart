import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kgmusic/core/design_system/kg_choice_row.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';

/// The caller decides what a choice means. Cancel/dismiss never returns a
/// quality, whether this changes a default or only a pending download batch.
Future<AudioQuality?> showQualityPicker(
  BuildContext context, {
  required AudioQuality? selected,
  String title = '默认播放音质',
  List<AudioQuality> choices = AudioQuality.values,
}) async {
  if (choices.isEmpty) return null;
  final origin = ModalRoute.of(context);
  final focused = FocusManager.instance.primaryFocus;
  final focusContext = focused?.context;
  final returnFocus =
      focusContext != null &&
          origin != null &&
          ModalRoute.of(focusContext) == origin
      ? focused
      : null;
  ModalRoute<dynamic>? sheet;
  final result = await showKgModalBottomSheet<AudioQuality>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      sheet ??= ModalRoute.of(sheetContext);
      return _AudioQualitySheet(
        title: title,
        selected: selected,
        choices: choices,
      );
    },
  );
  await sheet?.completed;
  if (context.mounted &&
      ModalRoute.isCurrentOf(context) == true &&
      returnFocus != null &&
      returnFocus.context != null &&
      returnFocus.canRequestFocus) {
    returnFocus.requestFocus();
  }
  return result;
}

class _AudioQualitySheet extends StatelessWidget {
  const _AudioQualitySheet({
    required this.title,
    required this.selected,
    required this.choices,
  });

  final String title;
  final AudioQuality? selected;
  final List<AudioQuality> choices;

  static const _shape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(26)),
  );

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final style = Theme.of(context).textTheme.bodyLarge!.copyWith(
      fontSize: 15,
      height: 1.15,
      color: colors.textPrimary,
    );
    return SafeArea(
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              FocusManager.instance.primaryFocus?.nextFocus(),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
              FocusManager.instance.primaryFocus?.previousFocus(),
        },
        child: FocusTraversalGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      for (final quality in choices)
                        _option(context, quality, style, colors),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: TextButton(
                  onPressed: () => _close(context),
                  child: const Text('取消'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(
    BuildContext context,
    AudioQuality quality,
    TextStyle style,
    KgColors colors,
  ) {
    final isSelected = quality == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      onTap: () => _close(context, quality),
      child: Material(
        shape: _shape,
        color: Colors.transparent,
        child: Ink(
          decoration: ShapeDecoration(
            shape: _shape,
            color: isSelected ? colors.selected : Colors.transparent,
          ),
          child: InkWell(
            autofocus:
                isSelected ||
                (!choices.contains(selected) && quality == choices.first),
            excludeFromSemantics: true,
            customBorder: _shape,
            onTap: () => _close(context, quality),
            child: KgChoiceRow(
              label: quality.label,
              detail: quality.detail,
              titleStyle: style,
              selected: isSelected,
            ),
          ),
        ),
      ),
    );
  }

  void _close(BuildContext context, [AudioQuality? quality]) {
    if (ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(quality);
    }
  }
}
