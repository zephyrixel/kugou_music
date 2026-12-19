import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? content,
  String cancelLabel = '取消',
  String confirmLabel = '确认',
  bool destructive = false,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  var answered = false;
  void answer(bool value) {
    if (answered) return;
    answered = true;
    navigator.pop(value);
  }

  final accepted = await GlassDialog.show<bool>(
    context: context,
    title: title,
    message: content,
    barrierDismissible: true,
    maxWidth: 320,
    actions: [
      GlassDialogAction(
        label: cancelLabel,
        isPrimary: destructive,
        onPressed: () => answer(false),
      ),
      GlassDialogAction(
        label: confirmLabel,
        isPrimary: !destructive,
        isDestructive: destructive,
        onPressed: () => answer(true),
      ),
    ],
  );
  return accepted == true;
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
    final cancel = GlassButton.custom(
      size: GlassButtonSize.large,
      onTap: () => Navigator.pop(context),
      child: const Text('取消'),
    );
    final confirm = GlassButton.custom(
      size: GlassButtonSize.large,
      style: GlassButtonStyle.prominent,
      onTap: _submit,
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
                  FormField<String>(
                    initialValue: widget.name,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? '请输入歌单名称'
                        : null,
                    builder: (field) => GlassFormField(
                      label: '歌单名称',
                      errorText: field.errorText,
                      child: GlassTextField(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        controller: _name,
                        autofocus: !widget.editing,
                        textInputAction: widget.editing
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onChanged: field.didChange,
                        onSubmitted: widget.editing ? null : (_) => _submit(),
                      ),
                    ),
                  ),
                  if (widget.editing) ...[
                    const SizedBox(height: KgSpacing.sm),
                    GlassFormField(
                      label: '简介',
                      child: GlassTextField(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        controller: _intro,
                        minLines: 2,
                        maxLines: 3,
                      ),
                    ),
                    const SizedBox(height: KgSpacing.sm),
                    GlassFormField(
                      label: '标签',
                      helperText: '用逗号分隔',
                      child: GlassTextField(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        controller: _tags,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                  ],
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
