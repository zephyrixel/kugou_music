import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// One continuous grouped surface for fields, with inset hairlines instead of
/// a separate outlined container around each editor.
class KgFormGroup extends StatelessWidget {
  const KgFormGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return Material(
      color: colors.surface,
      shape: RoundedSuperellipseBorder(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        side: BorderSide(
          color: MediaQuery.highContrastOf(context)
              ? colors.borderHighlight
              : colors.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// TextField/TextFormField keep editing, keyboard and validation semantics; the
/// group owns the shape. A stable caption and row tint replace a floating label.
InputDecoration kgFormInput(
  BuildContext context, {
  required String label,
  String? hint,
  String? error,
  String? helper,
}) {
  final colors = KgColors.of(context);
  final caption = WidgetStateTextStyle.resolveWith(
    (states) => TextStyle(
      color: states.contains(WidgetState.error)
          ? colors.error
          : states.contains(WidgetState.focused)
          ? colors.accentSecondary
          : colors.textMuted,
      fontSize: 15,
      fontWeight: FontWeight.w500,
    ),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    helperText: helper,
    counterText: '',
    isDense: true,
    filled: true,
    fillColor: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? colors.elevatedHigh
          : Colors.transparent,
    ),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    floatingLabelAlignment: FloatingLabelAlignment.start,
    labelStyle: caption,
    floatingLabelStyle: caption,
    contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
  );
}
