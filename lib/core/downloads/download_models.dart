import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';

enum DownloadState {
  queued,
  transferring,
  paused,
  publishing,
  ready,
  failed,
  removing,
}

enum DownloadProblem {
  unavailable('没有可下载的完整音频'),
  qualityUnavailable('首选音质不可用'),
  unsupportedFormat('不支持或无法辨认的音频格式'),
  invalidResponse('文件校验失败'),
  network('网络异常，请重试'),
  internal('下载任务暂时无法处理，请重试'),
  storage('无法写入，请检查存储空间'),
  missing('下载文件已丢失，请重试');

  const DownloadProblem(this.label);
  final String label;

  // The old catalog treated any unknown string as an error. Keep an unknown
  // problem as a generic failure on disk; callers still get its typed reason.
  String? get persistedCode => this == internal ? null : name;
}

class DownloadFailure implements Exception {
  const DownloadFailure(this.problem);
  final DownloadProblem problem;
}

extension AudioDownloadView on AudioDownload {
  DownloadState get status => DownloadState.values.byName(state);
  AudioQuality get preferred => AudioQuality.values.byName(requestedQuality);
  AudioQuality? get quality =>
      actualQuality == null ? null : AudioQuality.values.byName(actualQuality!);
  Song get song =>
      SongCodec.decode((jsonDecode(songData) as Map).cast<String, Object?>());
  DownloadProblem? get failure =>
      problem == null ? null : DownloadProblem.values.byName(problem!);
}

typedef DownloadGroupView = ({DownloadGroup group, List<AudioDownload> jobs});
typedef DownloadView = ({
  List<AudioDownload> jobs,
  List<DownloadGroupView> groups,
});

String? downloadHash(Song song, AudioQuality quality) {
  final hash = quality.hashFor(song)?.trim().toLowerCase();
  return hash == null || hash.isEmpty ? null : hash;
}

String downloadVersion(Song song, AudioQuality requested, bool allowLower) {
  final variants = [
    for (final quality in AudioQuality.values)
      if (quality == requested ||
          (allowLower && quality.index < requested.index))
        downloadHash(song, quality) ?? '',
  ];
  return sha256.convert(utf8.encode(jsonEncode(variants))).toString();
}

class LocalDownload {
  const LocalDownload(this.file, this.quality, this.release);
  final File file;
  final AudioQuality quality;
  final void Function() release;
}
