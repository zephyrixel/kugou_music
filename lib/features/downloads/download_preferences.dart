import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';

class DownloadPreferences extends ConsumerWidget {
  const DownloadPreferences({super.key, this.includeQueueLink = true});

  final bool includeQueueLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(appSettingsControllerProvider);
    final settings = controller.settings;
    return KgSettingsGroup(
      children: [
        KgSettingsTile(
          icon: Icons.graphic_eq_rounded,
          title: '首选下载音质',
          subtitle: settings.defaultDownloadQuality.label,
          onTap: () async {
            final quality = await showQualityPicker(
              context,
              selected: settings.defaultDownloadQuality,
              title: '首选下载音质',
            );
            if (quality == null || !context.mounted) return;
            try {
              await controller.setDefaultDownloadQuality(quality);
            } catch (_) {
              if (context.mounted) showAppError(context, '不能保存下载音质');
            }
          },
        ),
        if (Platform.isAndroid)
          KgToggleRow(
            title: '仅通过 Wi-Fi 下载',
            subtitle: '也允许以太网连接',
            value: settings.downloadWifiOnly,
            onChanged: (value) async {
              try {
                await controller.setDownloadWifiOnly(value);
              } catch (_) {
                if (context.mounted) showAppError(context, '不能保存网络设置');
              }
            },
          ),
        if (includeQueueLink)
          KgSettingsTile(
            icon: Icons.file_download_outlined,
            title: '下载管理',
            onTap: () => context.go('/library/downloads?tab=queue'),
          ),
      ],
    );
  }
}
