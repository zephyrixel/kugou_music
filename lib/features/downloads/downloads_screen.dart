import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:kgmusic/core/widgets/kg_choice_tabs.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/settings/settings_sections.dart';

enum _Section { files, queue }

enum _Action { pause, resume, retry, prioritize, remove }

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key, this.showQueue = false});
  final bool showQueue;

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  late var _section = widget.showQueue ? _Section.queue : _Section.files;
  final _selected = <int>{};
  bool _selecting = false;
  int? _group;

  @override
  Widget build(BuildContext context) {
    final manager = ref.watch(downloadManagerProvider);
    final data = ref.watch(downloadViewProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_section == _Section.files ? '已下载' : '下载管理'),
        actions: [
          if (_section == _Section.files &&
              data.value?.jobs.any(_complete) == true)
            TextButton(
              onPressed: () => setState(() {
                _selecting = !_selecting;
                _selected.clear();
              }),
              child: Text(_selecting ? '结束选择' : '选择'),
            ),
        ],
      ),
      body: KgContentWidth(
        child: manager == null
            ? const KgEmptyView('下载功能不可用')
            : data.when(
                loading: () => const KgLoadingView(label: '正在读取下载'),
                error: (_, _) => KgErrorView(
                  message: '无法读取下载',
                  onRetry: () async => ref.invalidate(downloadViewProvider),
                ),
                data: (value) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: KgChoiceTabs(
                        pill: true,
                        options: const {
                          _Section.files: '已下载',
                          _Section.queue: '队列',
                        },
                        value: _section,
                        onChanged: (section) => setState(() {
                          _section = section;
                          _selecting = false;
                          _selected.clear();
                        }),
                      ),
                    ),
                    Expanded(
                      child: _section == _Section.files
                          ? _files(
                              manager,
                              value.jobs.where(_complete).toList(),
                            )
                          : _queue(manager, value),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  bool _complete(AudioDownload job) => job.status == DownloadState.ready;

  Widget _files(DownloadManager manager, List<AudioDownload> files) {
    if (files.isEmpty) return const Center(child: KgEmptyView('还没有已下载的歌曲'));
    final songs = {
      for (final item in files) item.songId: item.song,
    }.values.toList();
    final request = PlaybackQueueRequest(
      origin: PlaybackQueueOrigin(
        kind: PlaybackQueueOriginKind.downloads,
        title: '已下载',
        totalCount: songs.length,
      ),
      songs: songs,
    );
    final selection = files.where((row) => _selected.contains(row.id)).toList();
    final size = files.fold<int>(0, (sum, row) => sum + (row.totalBytes ?? 0));
    return Column(
      children: [
        ListTile(
          title: Text('${files.length} 个文件 · ${_bytes(size)}'),
          subtitle: const Text('单独保存，清除播放缓存不会删除'),
          trailing: _selecting
              ? TextButton(
                  onPressed: () => setState(() {
                    _selected.clear();
                    if (selection.length != files.length) {
                      _selected.addAll(files.map((row) => row.id));
                    }
                  }),
                  child: Text(selection.length == files.length ? '取消全选' : '全选'),
                )
              : IconButton(
                  tooltip: '播放已下载歌曲',
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: () => playSong(
                    context,
                    ref,
                    songs.first,
                    queueRequest: request,
                  ),
                ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.only(
              bottom: PlaybackInsets.scrollPadding(context),
            ),
            itemCount: files.length,
            itemBuilder: (context, index) {
              final row = files[index];
              return ListTile(
                key: ValueKey('downloaded-${row.id}'),
                leading: _selecting
                    ? Checkbox(
                        value: _selected.contains(row.id),
                        onChanged: (_) => _toggle(row.id),
                      )
                    : const Icon(Icons.arrow_downward_rounded),
                title: Text(
                  row.song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${row.song.artistLabel} · ${row.quality?.label ?? '音频'} · ${_bytes(row.totalBytes ?? 0)}',
                ),
                onTap: _selecting
                    ? () => _toggle(row.id)
                    : () => playSong(
                        context,
                        ref,
                        row.song,
                        queueRequest: PlaybackQueueRequest.snapshot(
                          title: '已下载',
                          songs: songs,
                          kind: PlaybackQueueOriginKind.downloads,
                          id: '${row.id}/${row.songId}',
                        ),
                      ),
                trailing: _selecting
                    ? null
                    : IconButton(
                        tooltip: '移除下载',
                        onPressed: () => _delete(manager, [row]),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
              );
            },
          ),
        ),
        if (_selecting && selection.isNotEmpty)
          SafeArea(
            top: false,
            child: FilledButton.tonal(
              onPressed: () => _delete(manager, selection),
              child: Text('移除 ${selection.length} 项'),
            ),
          ),
      ],
    );
  }

  Widget _queue(DownloadManager manager, DownloadView view) {
    final groups = view.groups.where((item) => item.jobs.isNotEmpty).toList();
    final opened = groups.where((item) => item.group.id == _group).firstOrNull;
    final rows =
        opened?.jobs ?? view.jobs.where((row) => !_complete(row)).toList();
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: DownloadSettings()),
        SliverToBoxAdapter(
          child: StreamBuilder<bool>(
            stream: manager.networkChanges,
            initialData: manager.networkAllowed,
            builder: (context, state) => state.data == false
                ? const ListTile(
                    leading: Icon(Icons.wifi_rounded),
                    title: Text('等待 Wi-Fi 或以太网'),
                    subtitle: Text('已有进度保留，也可在上方关闭下载网络限制。'),
                  )
                : const SizedBox.shrink(),
          ),
        ),

        if (opened != null)
          SliverToBoxAdapter(
            child: ListTile(
              title: Text(opened.group.title),
              leading: IconButton(
                tooltip: '返回批次',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => setState(() => _group = null),
              ),
            ),
          )
        else if (groups.isNotEmpty)
          SliverList.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) => _batch(manager, groups[index]),
          ),
        if (rows.isEmpty)
          const SliverToBoxAdapter(child: KgEmptyView('没有待处理的下载'))
        else
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) => _task(manager, rows[index]),
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: PlaybackInsets.scrollPadding(context)),
        ),
      ],
    );
  }

  Widget _batch(DownloadManager manager, DownloadGroupView item) {
    final group = item.group;
    final ready = item.jobs.where(_complete).length;
    final failed = item.jobs
        .where((row) => row.status == DownloadState.failed)
        .length;
    final active = ready + failed < item.jobs.length;
    return ListTile(
      leading: const Icon(Icons.playlist_play_rounded),
      title: Text(group.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${group.paused ? '已暂停 · ' : ''}$ready/${item.jobs.length} 已完成${failed == 0 ? '' : ' · $failed 失败'}',
      ),
      onTap: () => setState(() => _group = group.id),
      trailing: KgGlassMenuButton<_Action>(
        icon: const Icon(Icons.more_horiz_rounded),
        tooltip: '批次操作',
        itemBuilder: (_) => [
          if (active)
            KgGlassMenuItem(
              value: group.paused ? _Action.resume : _Action.pause,
              label: group.paused ? '继续整批' : '暂停整批',
            ),
          if (failed > 0)
            const KgGlassMenuItem(value: _Action.retry, label: '重试失败项'),
          const KgGlassMenuItem(
            value: _Action.remove,
            label: '移除批次',
            destructive: true,
          ),
        ],
        onSelected: (action) => _perform(
          () => switch (action) {
            _Action.pause => manager.setGroupPaused(group.id, true),
            _Action.resume => manager.setGroupPaused(group.id, false),
            _Action.retry => manager.retryGroup(group.id),
            _Action.remove => manager.cancelGroup(group.id),
            _Action.prioritize => Future<void>.value(),
          },
        ),
      ),
    );
  }

  Widget _task(DownloadManager manager, AudioDownload row) {
    final status = row.status;
    final total = row.totalBytes;
    final ratio = total == null || total <= 0
        ? null
        : (row.receivedBytes / total).clamp(0.0, 1.0);
    final progress = switch (status) {
      DownloadState.queued => '排队中',
      DownloadState.transferring =>
        '${_bytes(row.receivedBytes)}${total == null ? '' : ' / ${_bytes(total)}'}',
      DownloadState.paused => '已暂停',
      DownloadState.publishing => '正在验证文件',
      DownloadState.ready => '已完成',
      DownloadState.failed => row.failure?.label ?? '下载失败',
      DownloadState.removing => '正在移除',
    };
    return ListTile(
      key: ValueKey('download-job-${row.id}'),
      title: Text(row.song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${row.quality?.label ?? row.preferred.label} · $progress'),
          if (status == DownloadState.transferring)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LinearProgressIndicator(
                value: ratio,
                semanticsLabel: '下载进度',
              ),
            ),
        ],
      ),
      trailing:
          status == DownloadState.ready || status == DownloadState.removing
          ? null
          : KgGlassMenuButton<_Action>(
              icon: const Icon(Icons.more_horiz_rounded),
              tooltip: '下载操作',
              itemBuilder: (_) => [
                if (status == DownloadState.queued ||
                    status == DownloadState.transferring)
                  const KgGlassMenuItem(value: _Action.pause, label: '暂停'),
                if (status == DownloadState.paused)
                  const KgGlassMenuItem(value: _Action.resume, label: '继续'),
                if (status == DownloadState.failed)
                  const KgGlassMenuItem(value: _Action.retry, label: '重试'),
                if (status == DownloadState.queued)
                  const KgGlassMenuItem(
                    value: _Action.prioritize,
                    label: '优先下载',
                  ),
                const KgGlassMenuItem(
                  value: _Action.remove,
                  label: '取消下载',
                  destructive: true,
                ),
              ],
              onSelected: (action) => _perform(
                () => switch (action) {
                  _Action.pause => manager.pause(row.id),
                  _Action.resume || _Action.retry => manager.resume(row.id),
                  _Action.prioritize => manager.prioritize(row.id),
                  _Action.remove => manager.remove(row.id),
                },
              ),
            ),
    );
  }

  void _toggle(int id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  Future<void> _delete(
    DownloadManager manager,
    List<AudioDownload> rows,
  ) async {
    final accepted = await confirmDialog(
      context,
      title: '移除 ${rows.length} 个下载？',
      content: '歌曲仍留在歌单里，本机离线文件会移除。',
      confirmLabel: '移除',
      destructive: true,
    );
    if (!mounted || !accepted) return;
    await _perform(() async {
      for (final row in rows) {
        await manager.remove(row.id);
      }
      if (mounted) {
        setState(() => _selected.removeAll(rows.map((row) => row.id)));
      }
    });
  }

  Future<void> _perform(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      if (mounted) showAppError(context, '下载操作未完成，请重试');
    }
  }
}

class DownloadSettings extends ConsumerWidget {
  const DownloadSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(appSettingsControllerProvider);
    final settings = controller.settings;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: KgSettingsGroup(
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
              if (quality != null && context.mounted) {
                try {
                  await controller.setDefaultDownloadQuality(quality);
                } catch (_) {
                  if (context.mounted) showAppError(context, '不能保存下载音质');
                }
              }
            },
          ),
          if (Platform.isAndroid)
            KgToggleRow(
              title: '仅通过 Wi-Fi 下载',
              value: settings.downloadWifiOnly,
              onChanged: (value) async {
                try {
                  await controller.setDownloadWifiOnly(value);
                } catch (_) {
                  if (context.mounted) showAppError(context, '不能保存网络设置');
                }
              },
            ),
        ],
      ),
    );
  }
}

String _bytes(int value) {
  const mb = 1024 * 1024;
  if (value >= mb) return '${(value / mb).toStringAsFixed(1)} MB';
  if (value >= 1024) return '${(value / 1024).toStringAsFixed(0)} KB';
  return '$value B';
}
