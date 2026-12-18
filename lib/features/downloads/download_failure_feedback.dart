import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/playback.dart';

enum DownloadRecovery { retry, retryCleanup, anotherQuality, openQueue }

typedef DownloadFailureFeedback = ({
  String reason,
  String advice,
  DownloadRecovery? recovery,
});

DownloadFailureFeedback downloadFailureFeedback(
  AudioDownload job, {
  required List<AudioQuality> alternatives,
  required bool inBatch,
  required bool batchPaused,
}) {
  if (job.status == DownloadState.removing) {
    return (
      reason: job.failure != null ? '移除未完成' : '等待清理',
      advice: '可再次尝试清理本机文件，不会重新下载。文件正在播放时会保留到播放结束。',
      recovery: DownloadRecovery.retryCleanup,
    );
  }
  final result = switch (job.failure) {
    DownloadProblem.internal => (
      reason: '下载任务暂时无法处理',
      advice: '可重试此任务。如果仍失败，请稍后再试。',
      recovery: DownloadRecovery.retry,
    ),
    DownloadProblem.network => (
      reason: '网络异常',
      advice: '检查网络连接后重试。可用的下载进度会保留。',
      recovery: DownloadRecovery.retry,
    ),
    DownloadProblem.storage => (
      reason: '无法写入文件',
      advice: '释放存储空间或确认存储可写后重试。',
      recovery: DownloadRecovery.retry,
    ),
    DownloadProblem.missing => (
      reason: '本机下载文件已丢失',
      advice: '重试可重新获取文件，不会移除歌单中的歌曲。',
      recovery: DownloadRecovery.retry,
    ),
    DownloadProblem.invalidResponse => (
      reason: '文件校验失败',
      advice: '重试获取文件。如果仍失败，请稍后再试。',
      recovery: DownloadRecovery.retry,
    ),
    DownloadProblem.unavailable => (
      reason: '没有可下载的完整音频',
      advice: '试听不支持下载；完整音频恢复后可在下载任务中重试。',
      recovery: null,
    ),
    DownloadProblem.qualityUnavailable || DownloadProblem.unsupportedFormat => (
      reason: job.failure!.label,
      advice: alternatives.isEmpty ? '当前没有可选的其他音质，可稍后再试。' : '可另选音质下载，原任务和批次不变。',
      recovery: alternatives.isEmpty ? null : DownloadRecovery.anotherQuality,
    ),
    null => (
      reason: '下载失败',
      advice: '可重试此任务。',
      recovery: DownloadRecovery.retry,
    ),
  };
  // Individual work can belong to more than one batch. Keep retry here
  // scoped to the existing whole-batch command, or use the global task list.
  if (inBatch && result.recovery != null) {
    return (
      reason: result.reason,
      advice: batchPaused ? '此批已暂停。前往下载任务查看单首恢复选项。' : '前往下载任务查看单首恢复选项。',
      recovery: DownloadRecovery.openQueue,
    );
  }
  return result;
}

List<AudioQuality> downloadQualityAlternatives(AudioDownload job) {
  final failure = job.failure;
  if (failure != DownloadProblem.qualityUnavailable &&
      failure != DownloadProblem.unsupportedFormat) {
    return const [];
  }
  final song = job.song;
  final previous = downloadHash(song, job.quality ?? job.preferred);
  return [
    for (final quality in AudioQuality.values)
      if (quality != job.preferred)
        if (downloadHash(song, quality) case final hash? when hash != previous)
          quality,
  ];
}
