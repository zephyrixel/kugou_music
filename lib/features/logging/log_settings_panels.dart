import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/formatters.dart';
import 'package:kgmusic/core/logging/app_log_level.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';

class LogLevelPanel extends StatelessWidget {
  const LogLevelPanel({
    super.key,
    required this.level,
    required this.nativeAvailable,
    required this.nativeError,
    required this.totalBytes,
    required this.onChanged,
  });

  final AppLogLevel level;
  final bool nativeAvailable;
  final String? nativeError;
  final int totalBytes;
  final ValueChanged<AppLogLevel> onChanged;

  @override
  Widget build(BuildContext context) => KgSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.monitor_heart_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '日志记录',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(formatByteSize(totalBytes)),
          ],
        ),
        const SizedBox(height: 12),
        _LogChoice(
          title: '记录等级',
          selection: level,
          choices: {for (final value in AppLogLevel.values) value: value.label},
          onChanged: onChanged,
        ),
        if (level == AppLogLevel.trace) ...[
          const SizedBox(height: 10),
          Text(
            '跟踪日志已临时启用，重启应用后将回落为调试等级。',
            style: TextStyle(color: KgColors.of(context).warning),
          ),
        ],
        if (!nativeAvailable) ...[
          const SizedBox(height: 10),
          Text(
            nativeError == null
                ? 'Native 日志当前不可用'
                : 'Native 日志不可用：$nativeError',
            style: TextStyle(color: KgColors.of(context).warning),
          ),
        ],
      ],
    ),
  );
}

class LogActionGroup extends StatelessWidget {
  const LogActionGroup({
    super.key,
    required this.onShare,
    required this.onSave,
    required this.onClear,
  });

  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => KgSettingsGroup(
    children: [
      KgSettingsTile(
        icon: Icons.share_outlined,
        title: '分享日志',
        subtitle: '通过系统分享面板发送诊断文件',
        onTap: onShare,
      ),
      KgSettingsTile(
        icon: Icons.save_alt_rounded,
        title: '另存为',
        subtitle: '选择位置保存文本日志',
        onTap: onSave,
      ),
      KgSettingsTile(
        icon: Icons.delete_outline_rounded,
        title: '清空日志',
        destructive: true,
        onTap: onClear,
      ),
    ],
  );
}

class LogFilters extends StatelessWidget {
  const LogFilters({
    super.key,
    required this.source,
    required this.minimumLevel,
    required this.onSourceChanged,
    required this.onMinimumLevelChanged,
  });

  final String source;
  final AppLogLevel minimumLevel;
  final ValueChanged<String> onSourceChanged;
  final ValueChanged<AppLogLevel> onMinimumLevelChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final sourceField = _LogChoice(
        title: '来源',
        selection: source,
        choices: const {
          'all': '全部',
          'flutter': 'Flutter',
          'native': 'Native / SDK',
        },
        onChanged: onSourceChanged,
      );
      final levelField = _LogChoice(
        title: '最低等级',
        selection: minimumLevel,
        choices: {
          for (final value in AppLogLevel.values)
            if (value != AppLogLevel.off) value: value.label,
        },
        onChanged: onMinimumLevelChanged,
      );
      if (constraints.maxWidth < 320 ||
          MediaQuery.textScalerOf(context).scale(14) > 21) {
        return Column(
          children: [sourceField, const SizedBox(height: 8), levelField],
        );
      }
      return Row(
        children: [
          Expanded(child: sourceField),
          const SizedBox(width: 12),
          Expanded(child: levelField),
        ],
      );
    },
  );
}

/// The same anchored, checkmarked menu as other in-app pickers. Keep the
/// trigger mounted across changes so closing the menu restores keyboard focus.
class _LogChoice<T extends Object> extends StatelessWidget {
  const _LogChoice({
    required this.title,
    required this.selection,
    required this.choices,
    required this.onChanged,
  });

  final String title;
  final T selection;
  final Map<T, String> choices;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      color: colors.elevatedHigh,
      shape: const StadiumBorder(),
      child: KgGlassMenuButton<T>(
        tooltip: '选择$title',
        initialValue: selection,
        itemBuilder: (_) => [
          for (final MapEntry(key: value, value: label) in choices.entries)
            KgGlassMenuItem(value: value, label: label),
        ],
        onSelected: (value) {
          if (value != selection) onChanged(value);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.bodySmall),
                      Text(choices[selection]!, style: text.titleSmall),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                ExcludeSemantics(
                  child: Icon(
                    Icons.unfold_more_rounded,
                    color: colors.textMuted,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
