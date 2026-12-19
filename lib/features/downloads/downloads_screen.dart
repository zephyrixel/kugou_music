import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/core/widgets/kg_back_button.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';
import 'package:kgmusic/core/widgets/kg_choice_tabs.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_overlays.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/play_song.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/downloads/download_failure_feedback.dart';
import 'package:kgmusic/features/downloads/download_preferences.dart';
import 'package:kgmusic/features/downloads/download_selection.dart';

enum _Section { files, queue }

enum _Action { pause, resume, retry, prioritize, details, remove }

// The catalog is still the source of truth. Queue rows subscribe by ID, while
// the page only follows visible structure and batch summaries.
final _downloadsById = Provider.autoDispose((ref) {
  final jobs = ref.watch(downloadViewProvider).value?.jobs ?? [];
  return {for (final job in jobs) job.id: job};
});

typedef _BatchSummary = ({
  DownloadGroup group,
  int count,
  int ready,
  int failed,
});

bool _complete(AudioDownload job) => job.state == DownloadState.ready.name;

class _DownloadList {
  const _DownloadList({
    this.files = const [],
    this.taskIds = const [],
    this.batches = const [],
    this.openBatch,
    this.counts = (active: 0, waiting: 0, attention: 0),
  });

  factory _DownloadList.queue(DownloadView view, int? openId) {
    final summaries = <_BatchSummary>[];
    DownloadGroupView? opened;
    _BatchSummary? openBatch;
    for (final batch in view.groups) {
      if (batch.jobs.isEmpty) continue;
      var ready = 0;
      var failed = 0;
      final uniqueIds = <int>{};
      for (final job in batch.jobs) {
        if (!uniqueIds.add(job.id)) continue;
        if (_complete(job)) ready++;
        if (job.state == DownloadState.failed.name) failed++;
      }
      final summary = (
        group: batch.group,
        count: uniqueIds.length,
        ready: ready,
        failed: failed,
      );
      if (batch.group.id == openId) {
        opened = batch;
        openBatch = summary;
      }
      summaries.add(summary);
    }
    final jobs = opened?.jobs ?? view.jobs.where((job) => !_complete(job));
    final unique = {for (final job in jobs) job.id: job};
    var active = 0;
    var waiting = 0;
    var attention = 0;
    if (opened == null) {
      for (final job in unique.values) {
        switch (job.status) {
          case DownloadState.failed:
          case DownloadState.removing when job.failure != null:
            attention++;
          case DownloadState.queued:
          case DownloadState.paused:
            waiting++;
          case DownloadState.transferring:
          case DownloadState.publishing:
          case DownloadState.removing:
            active++;
          case DownloadState.ready:
            break;
        }
      }
    }
    return _DownloadList(
      taskIds: unique.keys.toList(),
      batches: openBatch == null ? summaries : const [],
      openBatch: openBatch,
      counts: (active: active, waiting: waiting, attention: attention),
    );
  }

  final List<AudioDownload> files;
  final List<int> taskIds;
  final List<_BatchSummary> batches;
  final _BatchSummary? openBatch;
  final ({int active, int waiting, int attention}) counts;

  @override
  bool operator ==(Object other) =>
      other is _DownloadList &&
      listEquals(files, other.files) &&
      listEquals(taskIds, other.taskIds) &&
      listEquals(batches, other.batches) &&
      openBatch == other.openBatch &&
      counts == other.counts;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(files),
    Object.hashAll(taskIds),
    Object.hashAll(batches),
    openBatch,
    counts,
  );
}

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key, this.showQueue = false});
  final bool showQueue;

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  late var _section = widget.showQueue ? _Section.queue : _Section.files;
  final _selected = <int>{};
  final _recovering = <int>{};
  bool _selecting = false;
  int? _group;

  @override
  void didUpdateWidget(covariant DownloadsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showQueue != widget.showQueue) {
      _section = widget.showQueue ? _Section.queue : _Section.files;
      _selecting = false;
      _selected.clear();
      _group = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final manager = ref.watch(downloadManagerProvider);
    final section = _section;
    final openId = _group;
    final data = ref.watch(
      downloadViewProvider.select(
        (snapshot) => snapshot.whenData(
          (view) => section == _Section.files
              ? _DownloadList(files: view.jobs.where(_complete).toList())
              : _DownloadList.queue(view, openId),
        ),
      ),
    );
    return Scaffold(
      appBar: glass.GlassAppBar(
        toolbarHeight: kToolbarHeight,
        leading: KgBackButton.forRoute(context),
        title: const Text('下载管理'),
        actions: [
          if (_section == _Section.queue)
            KgGlassAction.icon(
              tooltip: '下载偏好设置',
              onPressed: _showDownloadPreferences,
              icon: const Icon(Icons.settings_outlined),
            ),
          if (_section == _Section.files &&
              data.value?.files.isNotEmpty == true)
            KgGlassAction(
              onPressed: () => setState(() {
                _selecting = !_selecting;
                _selected.clear();
              }),
              child: Text(_selecting ? '完成' : '选择'),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: KgChoiceTabs(
                        pill: true,
                        options: const {
                          _Section.files: '已下载',
                          _Section.queue: '下载队列',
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
                          ? _files(manager, value.files)
                          : _queue(manager, value),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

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
    final reserved = PlaybackInsets.bottomOf(context);
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            key: const PageStorageKey('offline-files-list'),
            padding: EdgeInsets.fromLTRB(
              12,
              4,
              12,
              _selecting && selection.isNotEmpty
                  ? 8
                  : PlaybackInsets.scrollPadding(context),
            ),
            itemCount: files.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return KgGlassRow(
                  title: _selecting
                      ? Semantics(
                          label: '已选 ${selection.length} 项',
                          excludeSemantics: true,
                          child: Text('${selection.length} 项'),
                        )
                      : Text('${files.length} 个文件 · ${_bytes(size)}'),
                  trailing: _selecting
                      ? KgGlassAction(
                          onPressed: () => setState(() {
                            _selected.clear();
                            if (selection.length != files.length) {
                              _selected.addAll(files.map((row) => row.id));
                            }
                          }),
                          child: Text(
                            selection.length == files.length ? '取消全选' : '全选',
                          ),
                        )
                      : KgGlassAction.icon(
                          tooltip: '播放已下载歌曲',
                          icon: const Icon(Icons.play_arrow_rounded),
                          onPressed: () => playSong(
                            context,
                            ref,
                            songs.first,
                            queueRequest: request,
                          ),
                        ),
                );
              }
              final row = files[index - 1];
              final song = row.song;
              final selected = _selected.contains(row.id);
              final quality = row.quality?.label ?? '音频';
              return Semantics(
                container: _selecting,
                checked: _selecting ? selected : null,
                child: KgGlassRow(
                  key: ValueKey('downloaded-${row.id}'),
                  leading: _songArtwork(song),
                  title: Text(
                    song.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    _selecting
                        ? '$quality · ${song.artistLabel}'
                        : '${song.artistLabel} · $quality · ${_bytes(row.totalBytes ?? 0)}',
                    maxLines: _selecting ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: _selecting
                      ? () => _toggle(row.id)
                      : () => playSong(
                          context,
                          ref,
                          song,
                          queueRequest: PlaybackQueueRequest.snapshot(
                            title: '已下载',
                            songs: songs,
                            kind: PlaybackQueueOriginKind.downloads,
                            id: '${row.id}/${row.songId}',
                          ),
                        ),
                  trailing: _selecting
                      ? DownloadSelection(selected: selected)
                      : KgGlassMenuButton<bool>(
                          tooltip: '管理${song.title}的离线文件',
                          icon: const Icon(Icons.more_horiz_rounded),
                          itemBuilder: (_) => const [
                            KgGlassMenuItem(
                              value: true,
                              label: '移除下载',
                              icon: Icons.delete_outline_rounded,
                              destructive: true,
                            ),
                          ],
                          onSelected: (_) => _delete(manager, [row]),
                        ),
                ),
              );
            },
          ),
        ),
        if (_selecting && selection.isNotEmpty)
          SafeArea(
            top: false,
            minimum: const EdgeInsets.symmetric(horizontal: 20),
            child: Padding(
              padding: EdgeInsets.only(bottom: reserved + 8, top: 4),
              child: SizedBox(
                width: double.infinity,
                child: KgGlassAction(
                  kind: KgGlassActionKind.secondary,
                  onPressed: () => _delete(manager, selection),
                  child: Text('移除 ${selection.length} 项'),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static const _listInsets = EdgeInsets.symmetric(horizontal: 12);

  Future<void> _showDownloadPreferences() => showKgModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('下载偏好', style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          const DownloadPreferences(includeQueueLink: false),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '清理播放缓存不会移除已下载的文件。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: KgColors.of(context).textMuted,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _queueHeading(BuildContext context, String label, {String? summary}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            if (summary != null)
              Text(
                summary,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: KgColors.of(context).textMuted,
                ),
              ),
          ],
        ),
      );

  Widget _queue(DownloadManager manager, _DownloadList view) {
    final groups = view.batches;
    final opened = view.openBatch;
    final rows = view.taskIds;
    return CustomScrollView(
      key: PageStorageKey('download-queue-${opened?.group.id ?? 'all'}'),
      slivers: [
        SliverToBoxAdapter(
          child: StreamBuilder<bool>(
            stream: manager.networkChanges,
            initialData: manager.networkAllowed,
            builder: (context, state) => state.data == false
                ? const KgGlassRow(
                    leading: Icon(Icons.wifi_rounded),
                    title: Text('等待 Wi-Fi 或以太网'),
                    subtitle: Text('进度已保留。可在下载偏好中调整网络限制。'),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        SliverToBoxAdapter(
          child: StreamBuilder<bool?>(
            stream: manager.backgroundChanges,
            initialData: manager.backgroundAvailable,
            builder: (context, state) => state.data == false
                ? const KgGlassRow(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('请保持应用在前台'),
                    subtitle: Text('系统未允许后台下载，切到后台时任务可能暂停。'),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        if (opened != null)
          SliverPadding(
            padding: _listInsets,
            sliver: SliverToBoxAdapter(
              child: _batch(manager, opened, opened: true),
            ),
          )
        else if (rows.isNotEmpty)
          SliverPadding(
            padding: _listInsets,
            sliver: SliverToBoxAdapter(
              child: _queueHeading(
                context,
                '下载任务',
                summary: [
                  if (view.counts.active > 0) '${view.counts.active} 项处理中',
                  if (view.counts.waiting > 0) '${view.counts.waiting} 项等待或暂停',
                  if (view.counts.attention > 0)
                    '${view.counts.attention} 项需处理',
                ].join(' · '),
              ),
            ),
          ),
        if (rows.isEmpty && groups.isEmpty && opened == null)
          const SliverToBoxAdapter(child: KgEmptyView('没有待处理的下载'))
        else
          SliverPadding(
            padding: _listInsets,
            sliver: SliverList.builder(
              itemCount: rows.length,
              findChildIndexCallback: (key) {
                final index = rows.indexOf((key as ValueKey<int>).value);
                return index == -1 ? null : index;
              },
              itemBuilder: (context, index) {
                final id = rows[index];
                return Consumer(
                  key: ValueKey(id),
                  builder: (context, ref, _) {
                    final row = ref.watch(
                      _downloadsById.select((jobs) => jobs[id]),
                    );
                    return row == null
                        ? const SizedBox.shrink()
                        : _task(manager, row, group: opened?.group);
                  },
                );
              },
            ),
          ),
        if (opened == null && groups.isNotEmpty) ...[
          SliverPadding(
            padding: _listInsets,
            sliver: SliverToBoxAdapter(child: _queueHeading(context, '下载批次')),
          ),
          SliverPadding(
            padding: _listInsets,
            sliver: SliverList.builder(
              itemCount: groups.length,
              itemBuilder: (context, index) => _batch(manager, groups[index]),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: SizedBox(height: PlaybackInsets.scrollPadding(context)),
        ),
      ],
    );
  }

  Widget _batch(
    DownloadManager manager,
    _BatchSummary item, {
    bool opened = false,
  }) {
    final (:group, :count, :ready, :failed) = item;
    final active = ready + failed < count;
    return KgGlassRow(
      leading: opened
          ? KgGlassAction.icon(
              tooltip: '返回批次列表',
              onPressed: () => setState(() => _group = null),
              icon: const Icon(Icons.chevron_left_rounded),
            )
          : const SizedBox(width: 42, child: Icon(Icons.playlist_play_rounded)),
      title: Text(group.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${group.paused ? '已暂停 · ' : ''}$ready/$count 已完成${failed == 0 ? '' : ' · $failed 失败'}',
      ),
      onTap: opened ? null : () => setState(() => _group = group.id),
      trailing: KgGlassMenuButton<_Action>(
        icon: const Icon(Icons.more_horiz_rounded),
        tooltip: '${group.title}的批次操作',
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
            _Action.prioritize || _Action.details => Future<void>.value(),
          },
        ),
      ),
    );
  }

  Widget _task(
    DownloadManager manager,
    AudioDownload row, {
    DownloadGroup? group,
  }) {
    final song = row.song;
    final status = row.status;
    final alternatives = status == DownloadState.failed
        ? downloadQualityAlternatives(row)
        : const <AudioQuality>[];
    final feedback =
        status == DownloadState.failed || status == DownloadState.removing
        ? downloadFailureFeedback(
            row,
            alternatives: alternatives,
            inBatch: group != null,
            batchPaused: group?.paused ?? false,
          )
        : null;
    final total = row.totalBytes;
    final ratio = total == null || total <= 0
        ? null
        : (row.receivedBytes / total).clamp(0.0, 1.0);
    final progress = switch (status) {
      DownloadState.queued ||
      DownloadState.transferring ||
      DownloadState.paused when group?.paused == true => '此批已暂停',
      DownloadState.queued => '排队中',
      DownloadState.transferring =>
        '${_bytes(row.receivedBytes)}${total == null ? '' : ' / ${_bytes(total)}'}',
      DownloadState.paused => '已暂停',
      DownloadState.publishing => '正在验证文件',
      DownloadState.ready => '已完成',
      DownloadState.failed => feedback!.reason,
      DownloadState.removing => feedback?.reason ?? '正在移除',
    };
    final menu =
        status == DownloadState.removing ||
            (status == DownloadState.ready && group == null)
        ? null
        : KgGlassMenuButton<_Action>(
            icon: const Icon(Icons.more_horiz_rounded),
            tooltip: '${song.title}的下载操作',
            itemBuilder: (_) => [
              if (feedback != null)
                const KgGlassMenuItem(value: _Action.details, label: '查看失败详情'),
              if (group == null &&
                  (status == DownloadState.queued ||
                      status == DownloadState.transferring))
                const KgGlassMenuItem(value: _Action.pause, label: '暂停'),
              if (group == null && status == DownloadState.paused)
                const KgGlassMenuItem(value: _Action.resume, label: '继续'),
              if (group == null &&
                  status == DownloadState.failed &&
                  feedback?.recovery != DownloadRecovery.retry)
                KgGlassMenuItem(
                  value: _Action.retry,
                  label: '重试',
                  enabled: !_recovering.contains(row.id),
                ),
              if (group == null && status == DownloadState.queued)
                const KgGlassMenuItem(value: _Action.prioritize, label: '优先下载'),
              KgGlassMenuItem(
                value: _Action.remove,
                label: group == null ? '取消所有批次中的该下载' : '移出本批次',
                icon: Icons.close_rounded,
                destructive: true,
              ),
            ],
            onSelected: (action) {
              if (action == _Action.details && feedback != null) {
                _showFailureDetails(feedback);
                return;
              }
              if (action == _Action.retry) {
                _recoverTask(manager, row, DownloadRecovery.retry, const []);
                return;
              }
              _perform(
                () => switch (action) {
                  _Action.pause => manager.pause(row.id),
                  _Action.resume || _Action.retry => manager.resume(row.id),
                  _Action.prioritize => manager.prioritize(row.id),
                  _Action.remove =>
                    group == null
                        ? manager.remove(row.id)
                        : manager.removeFromGroup(group.id, row.id),
                  _Action.details => Future<void>.value(),
                },
              );
            },
          );
    final recovery = feedback?.recovery;
    return KgGlassRow(
      key: ValueKey('download-job-${row.id}'),
      leading: _songArtwork(song),
      title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${row.quality?.label ?? row.preferred.label} · $progress'),
          if (status == DownloadState.transferring && group?.paused != true)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: KgLinearProgress(value: ratio, label: '下载进度'),
            ),
        ],
      ),
      trailing: recovery == null
          ? menu
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _recoveryButton(
                  manager,
                  row,
                  song.title,
                  recovery,
                  alternatives,
                ),
                if (menu != null)
                  menu
                else if (feedback?.advice != null)
                  KgGlassAction.icon(
                    tooltip: '查看失败详情',
                    icon: const Icon(Icons.info_outline_rounded),
                    onPressed: () => _showFailureDetails(feedback!),
                  ),
              ],
            ),
    );
  }

  Future<void> _showFailureDetails(DownloadFailureFeedback feedback) =>
      glass.GlassDialog.show<void>(
        context: context,
        title: feedback.reason,
        message: feedback.advice,
        actions: [
          glass.GlassDialogAction(
            label: '知道了',
            isPrimary: true,
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      );

  Widget _recoveryButton(
    DownloadManager manager,
    AudioDownload row,
    String songTitle,
    DownloadRecovery action,
    List<AudioQuality> alternatives,
  ) {
    final (label, icon) = switch (action) {
      DownloadRecovery.retry => ('重试下载', Icons.refresh_rounded),
      DownloadRecovery.retryCleanup => (
        '重试移除',
        Icons.cleaning_services_outlined,
      ),
      DownloadRecovery.anotherQuality => ('另选音质', Icons.graphic_eq_rounded),
      DownloadRecovery.openQueue => ('查看下载任务', Icons.arrow_outward_rounded),
    };
    return KgGlassAction.icon(
      key: ValueKey('download-recovery-${row.id}'),
      onPressed: _recovering.contains(row.id)
          ? null
          : () => _recoverTask(manager, row, action, alternatives),
      icon: Icon(icon),
      tooltip: label,
      semanticLabel: '$label：$songTitle，${row.preferred.label}音质',
    );
  }

  Future<void> _recoverTask(
    DownloadManager manager,
    AudioDownload row,
    DownloadRecovery action,
    List<AudioQuality> alternatives,
  ) async {
    if (action == DownloadRecovery.openQueue) {
      setState(() => _group = null);
      return;
    }
    if (_recovering.contains(row.id)) return;
    setState(() => _recovering.add(row.id));
    final generation = manager.session.generation;
    try {
      if (action == DownloadRecovery.retryCleanup) {
        await manager.remove(row.id);
      } else if (action == DownloadRecovery.retry) {
        await manager.resume(row.id);
        if (mounted && manager.session.isCurrent(generation)) {
          showAppMessage(context, '已提交重试，不会更改音质');
        }
      } else {
        final quality = await showQualityPicker(
          context,
          selected: null,
          choices: alternatives,
          title: '另选下载音质',
        );
        if (quality == null ||
            !mounted ||
            !manager.session.isCurrent(generation)) {
          return;
        }
        // Different quality is a new request, not an edit to a shared task.
        await manager.enqueue(
          row.song.title,
          [row.song],
          quality: quality,
          allowLower: false,
        );
        if (mounted && manager.session.isCurrent(generation)) {
          showAppMessage(context, '已提交${quality.label}下载请求，原任务保留');
        }
      }
    } on DownloadFailure catch (failure) {
      if (mounted && manager.session.isCurrent(generation)) {
        showAppError(context, failure.problem.label);
      }
    } catch (_) {
      if (mounted && manager.session.isCurrent(generation)) {
        showAppError(
          context,
          action == DownloadRecovery.retryCleanup
              ? '未能移除文件，请稍后再试'
              : '未能提交下载重试，请稍后再试',
        );
      }
    } finally {
      if (mounted) setState(() => _recovering.remove(row.id));
    }
  }

  Widget _songArtwork(Song song) => SongArtwork(
    url: song.artworkUrl,
    cacheId: 'song:${song.id}',
    size: 42,
    radius: 7,
  );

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

String _bytes(int value) {
  const mb = 1024 * 1024;
  if (value >= mb) return '${(value / mb).toStringAsFixed(1)} MB';
  if (value >= 1024) return '${(value / 1024).toStringAsFixed(0)} KB';
  return '$value B';
}
