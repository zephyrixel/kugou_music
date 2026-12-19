import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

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
    return glass.GlassListTile(
      leading: Icon(icon, color: color, size: 20),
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
  Widget build(BuildContext context) => GestureDetector(
    // The switch remains the sole keyboard/screen-reader action. Tapping the
    // rest of the row with a pointer is still a convenience, as before.
    excludeFromSemantics: true,
    behavior: HitTestBehavior.opaque,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    child: MergeSemantics(
      child: glass.GlassListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: glass.GlassSwitch(value: value, onChanged: onChanged),
      ),
    ),
  );
}

/// Grouped library surface shared by settings, downloads and diagnostics.
class KgSettingsGroup extends StatelessWidget {
  const KgSettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => glass.GlassGroupedSection(
    margin: EdgeInsets.zero,
    surfaceStyle: glass.GlassSurfaceStyle.solid,
    color: KgColors.of(context).elevated,
    children: children,
  );
}
