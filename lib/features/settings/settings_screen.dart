import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/widgets/kg_back_button.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/downloads/download_preferences.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';
import 'package:kgmusic/features/settings/settings_sections.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  AudioCacheUsage? _usage;
  int? _pendingLimitBytes;
  bool _changingQuality = false;
  bool _updatingLimit = false;
  bool _clearingCache = false;
  bool _loadingUsage = true;
  bool _updatingTransparency = false;
  bool _updatingGlass = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshUsage());
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(appSettingsControllerProvider);
    final settings = controller.settings;
    final limitBytes = _pendingLimitBytes ?? settings.audioCacheMaxBytes;
    return Scaffold(
      backgroundColor: KgColors.of(context).surface,
      appBar: glass.GlassAppBar(
        toolbarHeight: kToolbarHeight,
        leading: KgBackButton.forRoute(context),
        title: const Text('设置'),
      ),
      body: KgContentWidth(
        maxWidth: KgBreakpoints.readingMaxWidth,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            KgSpacing.lg,
            KgSpacing.sm,
            KgSpacing.lg,
            PlaybackInsets.scrollPadding(context, extra: 32),
          ),
          children: [
            const KgSectionHeader(title: '外观'),
            const SizedBox(height: KgSpacing.sm),
            KgSettingsGroup(
              children: [
                if (KgGlassSettings.supportsQualitySelection)
                  _GlassRenderingChoice(
                    value: settings.glassRendering,
                    enabled:
                        !_updatingGlass && !KgGlassSettings.solidOf(context),
                    onChanged: _changeGlassRendering,
                  ),
                KgToggleRow(
                  title: '降低透明度',
                  subtitle: '用实色显示导航、迷你播放条和浮层，保留操作。',
                  value: settings.reduceTransparency,
                  onChanged: _updatingTransparency ? null : _changeTransparency,
                ),
              ],
            ),
            const SizedBox(height: KgSpacing.section),
            const KgSectionHeader(title: '播放'),
            const SizedBox(height: KgSpacing.sm),
            PlaybackSettingsGroup(
              quality: settings.defaultPlaybackQuality,
              busy: _changingQuality,
              onChooseQuality: () =>
                  _chooseQuality(settings.defaultPlaybackQuality),
            ),
            const SizedBox(height: KgSpacing.section),
            const KgSectionHeader(title: '存储'),
            const SizedBox(height: KgSpacing.sm),
            StorageSettingsPanel(
              usage: _usage,
              loadingUsage: _loadingUsage,
              limitBytes: limitBytes,
              busy: _updatingLimit,
              onChangeEnd: _saveLimit,
            ),
            if (ref.watch(downloadManagerProvider) != null) ...[
              const SizedBox(height: KgSpacing.section),
              const KgSectionHeader(title: '下载'),
              const SizedBox(height: KgSpacing.sm),
              const DownloadPreferences(),
            ],
            const SizedBox(height: KgSpacing.section),
            const KgSectionHeader(title: '维护与诊断'),
            const SizedBox(height: KgSpacing.sm),
            SettingsActionGroup(
              clearingCache: _clearingCache,
              onClearCache: _clearCaches,
              onOpenLogs: () => context.push('/account/logs'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeGlassRendering(GlassRendering rendering) async {
    final controller = ref.read(appSettingsControllerProvider);
    if (controller.settings.glassRendering == rendering) return;
    setState(() => _updatingGlass = true);
    try {
      await controller.setGlassRendering(rendering);
    } catch (_) {
      if (mounted) showAppError(context, '未能保存玻璃效果');
    } finally {
      if (mounted) setState(() => _updatingGlass = false);
    }
  }

  Future<void> _changeTransparency(bool reduce) async {
    setState(() => _updatingTransparency = true);
    try {
      await ref
          .read(appSettingsControllerProvider)
          .setReduceTransparency(reduce);
    } catch (_) {
      if (mounted) showAppError(context, '未能保存外观设置');
    } finally {
      if (mounted) setState(() => _updatingTransparency = false);
    }
  }

  Future<void> _chooseQuality(AudioQuality current) async {
    final selected = await showQualityPicker(context, selected: current);
    if (selected == null || selected == current || !mounted) return;
    setState(() => _changingQuality = true);
    try {
      await ref.read(audioHandlerProvider).setPlaybackQuality(selected);
    } catch (_) {
      if (mounted) showAppError(context, '默认播放音质设置失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _changingQuality = false);
    }
  }

  Future<void> _saveLimit(double value) async {
    final bytes = _bytesFromSlider(value);
    setState(() {
      _pendingLimitBytes = bytes;
      _updatingLimit = true;
    });
    var saved = false;
    try {
      await ref
          .read(appSettingsControllerProvider)
          .setAudioCacheMaxBytes(bytes);
      saved = true;
      await ref.read(audioCacheProvider).setMaxBytes(bytes);
      await _refreshUsage(showLoading: false);
    } catch (_) {
      if (mounted) {
        showAppError(
          context,
          saved ? '缓存上限已保存，现有缓存将在稍后自动整理' : '缓存上限保存失败，请稍后重试',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _pendingLimitBytes = null;
          _updatingLimit = false;
        });
      }
    }
  }

  Future<void> _clearCaches() async {
    final accepted = await confirmDialog(
      context,
      title: '清理临时缓存？',
      content: '将清理可重新获取的歌曲、图片和临时数据，账号与音乐库不会受到影响。',
      confirmLabel: '清理',
    );
    if (accepted != true || !mounted) return;
    setState(() => _clearingCache = true);
    try {
      await ref.read(cacheCoordinatorProvider).clearTransientCaches();
      await _refreshUsage(showLoading: false);
      if (mounted) showAppMessage(context, '临时缓存已清理');
    } catch (_) {
      if (mounted) showAppError(context, '临时缓存清理失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _clearingCache = false);
    }
  }

  Future<void> _refreshUsage({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _usage = null;
        _loadingUsage = true;
      });
    }
    try {
      final usage = await ref.read(audioCacheProvider).usage();
      if (mounted) {
        setState(() {
          _usage = usage;
          _loadingUsage = false;
        });
      }
    } catch (_) {
      // Capacity statistics are informative and should not block settings.
      if (mounted) setState(() => _loadingUsage = false);
    }
  }

  int _bytesFromSlider(double value) =>
      AudioCacheLimits.normalize((value * AudioCacheLimits.mebibyte).round());
}

class _GlassRenderingChoice extends StatelessWidget {
  const _GlassRenderingChoice({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final GlassRendering value;
  final bool enabled;
  final ValueChanged<GlassRendering> onChanged;

  static const labels = {
    GlassRendering.automatic: '自动',
    GlassRendering.standard: '标准',
    GlassRendering.premium: '高质量',
  };

  @override
  Widget build(BuildContext context) => KgGlassMenuButton<GlassRendering>(
    tooltip: '选择玻璃效果',
    initialValue: value,
    enabled: enabled,
    onSelected: onChanged,
    itemBuilder: (_) => [
      for (final entry in labels.entries)
        KgGlassMenuItem(value: entry.key, label: entry.value),
    ],
    child: glass.GlassListTile(
      title: const Text('玻璃效果'),
      trailing: Text(
        labels[value]!,
        style: TextStyle(color: KgColors.of(context).textMuted),
      ),
    ),
  );
}
