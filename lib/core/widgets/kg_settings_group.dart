import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';

class KgSettingsTile extends StatelessWidget {
  const KgSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.enabled = true,
    this.destructive = false,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool enabled;
  final bool destructive;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? KgColors.of(context).disabled
        : destructive
        ? KgColors.of(context).error
        : null;
    return ListTile(
      enabled: enabled,
      minLeadingWidth: 32,
      horizontalTitleGap: KgSpacing.sm,
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: KgColors.of(context).borderSubtle,
          borderRadius: BorderRadius.circular(KgRadii.small),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: color == null ? null : TextStyle(color: color)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: enabled
                    ? KgColors.of(context).textMuted
                    : KgColors.of(context).disabled,
              ),
            ),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: enabled
                      ? KgColors.of(context).textMuted
                      : KgColors.of(context).disabled,
                )),
      onTap: enabled ? onTap : null,
    );
  }
}

/// Keep the switch appearance consistent on our Android and desktop targets
/// without changing how the surrounding route interprets platform gestures.
class KgToggleRow extends StatelessWidget {
  const KgToggleRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(platform: TargetPlatform.iOS),
    child: SwitchListTile.adaptive(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    ),
  );
}

/// Shared visual container for compact settings made from [ListTile] rows.
class KgSettingsGroup extends StatelessWidget {
  const KgSettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => KgSurface(
    padding: EdgeInsets.zero,
    color: KgColors.of(context).elevated,
    gradient: null,
    radius: 14,
    child: Column(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) const Divider(height: 1, indent: 60, endIndent: 16),
          children[index],
        ],
      ],
    ),
  );
}
