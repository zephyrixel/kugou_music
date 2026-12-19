import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// One continuous grouped surface for fields, with inset hairlines instead of
/// a separate outlined container around each editor.
class KgFormGroup extends StatelessWidget {
  const KgFormGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => glass.GlassGroupedSection(
    margin: EdgeInsets.zero,
    surfaceStyle: glass.GlassSurfaceStyle.solid,
    color: KgColors.of(context).surface,
    children: children,
  );
}

/// A persistent label and inline message around the library's editable field.
class KgFormField extends StatelessWidget {
  const KgFormField({
    super.key,
    required this.label,
    this.hint,
    this.error,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.maxLength,
    this.inputFormatters,
    this.autofillHints = const <String>[],
  });

  final String label;
  final String? hint;
  final String? error;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final typeface = kgTextFieldTypeface(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 8),
      child: Semantics(
        liveRegion: error != null,
        child: glass.GlassFormField(
          label: label,
          errorText: error,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          child: Semantics(
            label: label,
            child: glass.GlassTextField(
              controller: controller,
              focusNode: focusNode,
              placeholder: hint,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              maxLength: maxLength,
              inputFormatters: inputFormatters,
              autofillHints: autofillHints,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              selectionControls: kgTextSelectionControls,
              textStyle: typeface,
              placeholderStyle: typeface,
              padding: const EdgeInsets.symmetric(vertical: 8),
              surfaceStyle: glass.GlassSurfaceStyle.solid,
              color: const Color(0x00000000),
              interactionBehavior: glass.GlassInteractionBehavior.none,
            ),
          ),
        ),
      ),
    );
  }
}
