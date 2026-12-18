import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/downloads/download_prompt.dart';

enum SongDownloadAction { direct, chooseQuality, manage, retry }

// Index once per queue update, rather than scanning every download for
// each visible row when only the byte counts change.
final _downloadJobsBySong =
    Provider.autoDispose<Map<String, List<AudioDownload>>>((ref) {
      final jobs = ref.watch(downloadViewProvider).value?.jobs;
      final index = <String, List<AudioDownload>>{};
      for (final job in jobs ?? const <AudioDownload>[]) {
        (index[job.songId] ??= []).add(job);
      }
      return index;
    });

final _songDownloadState = Provider.autoDispose.family<DownloadState?, Song>((
  ref,
  song,
) {
  return ref.watch(
    _downloadJobsBySong.select((index) {
      final states = {
        for (final row in index[song.id] ?? const <AudioDownload>[])
          if (_matches(row, song)) row.status,
      };
      return const [
        DownloadState.ready,
        DownloadState.transferring,
        DownloadState.publishing,
        DownloadState.queued,
        DownloadState.paused,
        DownloadState.failed,
      ].where(states.contains).firstOrNull;
    }),
  );
});

bool _matches(AudioDownload row, Song song) {
  if (row.songId != song.id) return false;
  final actual = row.quality ?? row.preferred;
  final hash = downloadHash(song, actual);
  if (hash != null && hash == downloadHash(row.song, actual)) return true;
  return row.resourceVersion ==
      downloadVersion(song, row.preferred, row.allowLower);
}

List<KgGlassMenuItem<Enum>> songDownloadActions(WidgetRef ref, Song song) {
  if (ref.watch(downloadManagerProvider) == null) return [];
  final state = ref.watch(_songDownloadState(song));
  final primary = switch (state) {
    DownloadState.ready => (
      SongDownloadAction.manage,
      '查看已下载',
      Icons.check_circle_outline_rounded,
    ),
    DownloadState.failed => (
      SongDownloadAction.retry,
      '重试下载',
      Icons.refresh_rounded,
    ),
    DownloadState.paused => (
      SongDownloadAction.manage,
      '下载已暂停 · 查看队列',
      Icons.pause_circle_outline_rounded,
    ),
    DownloadState.removing ||
    null => (SongDownloadAction.direct, '下载歌曲', Icons.file_download_outlined),
    _ => (SongDownloadAction.manage, '查看下载进度', Icons.file_download_outlined),
  };
  return [
    KgGlassMenuItem(
      value: primary.$1,
      label: primary.$2,
      icon: primary.$3,
      startsGroup: true,
    ),
    KgGlassMenuItem(
      value: SongDownloadAction.chooseQuality,
      label: '下载为…',
      icon: Icons.graphic_eq_rounded,
    ),
  ];
}

Future<void> runSongDownloadAction(
  BuildContext context,
  WidgetRef ref,
  Song song,
  SongDownloadAction action,
) async {
  switch (action) {
    case SongDownloadAction.direct:
      await downloadAtPreferredQuality(
        context,
        ref,
        title: song.title,
        songs: () async => [song],
      );
    case SongDownloadAction.chooseQuality:
      await showDownloadPrompt(
        context,
        ref,
        title: song.title,
        songs: () async => [song],
      );
    case SongDownloadAction.manage:
      final files = ref.read(_songDownloadState(song)) == DownloadState.ready;
      context.go(files ? '/library/downloads' : '/library/downloads?tab=queue');
    case SongDownloadAction.retry:
      final targets = ref.read(_downloadJobsBySong)[song.id];
      final failed = targets
          ?.where(
            (row) => row.status == DownloadState.failed && _matches(row, song),
          )
          .firstOrNull;
      final manager = ref.read(downloadManagerProvider);
      if (failed == null || manager == null) return;
      try {
        await manager.resume(failed.id);
        if (context.mounted) showAppMessage(context, '已请求重试下载');
      } catch (_) {
        if (context.mounted) showAppError(context, '无法重试下载，请稍后再试');
      }
  }
}
