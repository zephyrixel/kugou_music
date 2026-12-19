import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';

String playbackIssueExplanation(PlaybackIssueKind kind) => switch (kind) {
  PlaybackIssueKind.denied => '当前账号无法播放完整歌曲',
  PlaybackIssueKind.unavailable => '这首歌曲暂不可用',
  PlaybackIssueKind.downloadedFileMissing => '找不到本机的离线文件',
  PlaybackIssueKind.loadFailed => '歌曲加载失败',
  PlaybackIssueKind.startFailed => '播放未能开始',
};

class PlayerIssueNotice extends StatelessWidget {
  const PlayerIssueNotice({
    super.key,
    required this.handler,
    required this.issue,
  });

  final MusicAudioHandler handler;
  final PlaybackIssue issue;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final explanation = playbackIssueExplanation(issue.kind);
    final title = issue.song.title;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.elevatedHigh,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(color: colors.borderHighlight),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                CupertinoIcons.exclamationmark_circle,
                color: colors.error,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                key: ValueKey((issue.song.id, issue.kind)),
                liveRegion: ModalRoute.isCurrentOf(context) != false,
                label: '$title，$explanation',
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        explanation,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (issue.canRetry)
              KgGlassAction(
                key: const ValueKey('retry-playback-issue'),
                onPressed: () => handler.retryPlaybackIssue(issue),
                minimumSize: const Size(52, 48),
                child: const Text('重试'),
              )
            else
              const SizedBox(width: 8, height: 48),
          ],
        ),
      ),
    );
  }
}
