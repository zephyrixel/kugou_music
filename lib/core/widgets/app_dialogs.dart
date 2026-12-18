import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/widgets/kg_form_group.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? content,
  String cancelLabel = '取消',
  String confirmLabel = '确认',
  bool destructive = false,
}) async {
  final accepted = await showKgDialog<bool>(
    context: context,
    builder: (context) => _ConfirmationSurface(
      title: title,
      message: content,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      destructive: destructive,
    ),
  );
  return accepted == true;
}

/// A short interruption, not a miniature form. Keep both choices inline
/// at regular sizes and stack them when dynamic type makes the labels long.
class _ConfirmationSurface extends StatelessWidget {
  const _ConfirmationSurface({
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.destructive,
  });

  final String title;
  final String? message;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
    const radius = 30.0;
    final cancel = FilledButton.tonal(
      autofocus: true,
      onPressed: () => Navigator.pop(context, false),
      child: Text(cancelLabel, textAlign: TextAlign.center),
    );
    final confirm = FilledButton(
      style: destructive
          ? FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            )
          : null,
      onPressed: () => Navigator.pop(context, true),
      child: Text(confirmLabel, textAlign: TextAlign.center),
    );
    return Dialog(
      key: const ValueKey('kg-confirmation'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      constraints: const BoxConstraints(maxWidth: 320, minWidth: 240),
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
      child: KgGlass(
        radius: radius,
        role: KgGlassRole.menu,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (message case final content?) ...[
                const SizedBox(height: 7),
                Text(
                  content,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                ),
              ],
              const SizedBox(height: 20),
              if (largeText)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [confirm, const SizedBox(height: 8), cancel],
                )
              else
                Row(
                  children: [
                    Expanded(child: cancel),
                    const SizedBox(width: 8),
                    Expanded(child: confirm),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple name + optional private switch dialog.
Future<({String name, bool private})?> promptPlaylistName(
  BuildContext context, {
  required String title,
  String confirmLabel = '确认',
  String? initialName,
  bool initialPrivate = false,
  bool showPrivate = true,
}) async {
  final result = await showKgModalBottomSheet<_PlaylistDraft>(
    context: context,
    task: true,
    builder: (_) => _PlaylistFormDialog(
      title: title,
      confirmLabel: confirmLabel,
      name: initialName ?? '',
      private: initialPrivate,
      showPrivate: showPrivate,
    ),
  );
  return result == null ? null : (name: result.name, private: result.private);
}

/// Edit dialog for name / intro / tags / private.
Future<({String name, String intro, String tags, bool private})?>
promptPlaylistEdit(
  BuildContext context, {
  required String name,
  required String intro,
  required String tags,
  required bool private,
}) => showKgModalBottomSheet<_PlaylistDraft>(
  context: context,
  task: true,
  builder: (_) => _PlaylistFormDialog(
    title: '编辑歌单',
    confirmLabel: '保存',
    name: name,
    intro: intro,
    tags: tags,
    private: private,
    editing: true,
  ),
);

typedef _PlaylistDraft = ({
  String name,
  String intro,
  String tags,
  bool private,
});

/// Controllers live for the complete route lifetime, including its exit
/// animation. Invalid input stays in the form instead of silently cancelling.
class _PlaylistFormDialog extends StatefulWidget {
  const _PlaylistFormDialog({
    required this.title,
    required this.confirmLabel,
    required this.name,
    required this.private,
    this.intro = '',
    this.tags = '',
    this.editing = false,
    this.showPrivate = true,
  });

  final String title;
  final String confirmLabel;
  final String name;
  final String intro;
  final String tags;
  final bool private;
  final bool editing;
  final bool showPrivate;

  @override
  State<_PlaylistFormDialog> createState() => _PlaylistFormDialogState();
}

class _PlaylistFormDialogState extends State<_PlaylistFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _intro = TextEditingController(text: widget.intro);
  late final _tags = TextEditingController(text: widget.tags);
  late bool _private = widget.private;

  @override
  void dispose() {
    _name.dispose();
    _intro.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(ModalRoute.isCurrentOf(context) ?? false)) return;
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<_PlaylistDraft>(context, (
      name: _name.text.trim(),
      intro: _intro.text.trim(),
      tags: _tags.text.trim(),
      private: _private,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
    final cancel = FilledButton.tonal(
      onPressed: () => Navigator.pop(context),
      child: const Text('取消'),
    );
    final confirm = FilledButton(
      onPressed: _submit,
      child: Text(widget.confirmLabel),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
    return Column(
      key: const ValueKey('playlist-editor-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: largeText
              ? Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: cancel),
                        const SizedBox(width: 12),
                        Expanded(child: confirm),
                      ],
                    ),
                    const SizedBox(height: 8),
                    title,
                  ],
                )
              : Row(
                  children: [
                    cancel,
                    Expanded(child: title),
                    confirm,
                  ],
                ),
        ),
        Flexible(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KgFormGroup(
                    children: [
                      TextFormField(
                        contextMenuBuilder: kgTextSelectionToolbar,
                        selectionControls: kgTextSelectionControls,
                        controller: _name,
                        autofocus: !widget.editing,
                        textInputAction: widget.editing
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: widget.editing
                            ? null
                            : (_) => _submit(),
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? '请输入歌单名称'
                            : null,
                        decoration: kgFormInput(context, label: '歌单名称'),
                      ),
                      if (widget.editing) ...[
                        TextFormField(
                          contextMenuBuilder: kgTextSelectionToolbar,
                          selectionControls: kgTextSelectionControls,
                          controller: _intro,
                          minLines: 2,
                          maxLines: 3,
                          decoration: kgFormInput(context, label: '简介'),
                        ),
                        TextFormField(
                          contextMenuBuilder: kgTextSelectionToolbar,
                          selectionControls: kgTextSelectionControls,
                          controller: _tags,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: kgFormInput(
                            context,
                            label: '标签',
                            helper: '用逗号分隔',
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.showPrivate) ...[
                    const SizedBox(height: KgSpacing.sm),
                    KgSettingsGroup(
                      children: [
                        KgToggleRow(
                          title: '设为私密',
                          value: _private,
                          onChanged: (value) =>
                              setState(() => _private = value),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
