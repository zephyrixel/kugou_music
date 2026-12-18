import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/features/account/account_avatar_button.dart';

class DiscoverHeader extends StatelessWidget {
  const DiscoverHeader({super.key});

  @override
  Widget build(BuildContext context) => const KgPageHeader(
    title: '首页',
    padding: EdgeInsets.zero,
    actions: [AccountAvatarButton()],
  );
}

class DailyRecommendationHero extends StatelessWidget {
  const DailyRecommendationHero({
    super.key,
    required this.songs,
    required this.loading,
    required this.onPlay,
    required this.failed,
    required this.onRetry,
  });

  final List<Song> songs;
  final bool loading;
  final bool failed;
  final VoidCallback? onPlay;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final song = songs.firstOrNull;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 650;
        final width = constraints.maxWidth;
        final imageWidth = wide ? width * 0.56 : width;
        final image = SongArtwork(
          url: song?.artworkUrl,
          cacheId: 'song:${song?.id ?? 'daily'}',
          revealFirstFrame: true,
          size: imageWidth,
          displayHeight: (imageWidth * 0.61).clamp(144, 244),
          radius: 12,
        );
        final information = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('根据你的收听推荐', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 3),
            Text('每日推荐', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 3),
            Text(
              loading
                  ? '正在加载'
                  : failed
                  ? '暂时无法加载'
                  : songs.isEmpty
                  ? '暂无推荐'
                  : '${songs.length} 首歌曲',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            ),
          ],
        );
        final action = FilledButton.tonalIcon(
          onPressed: failed ? onRetry : onPlay,
          style: failed
              ? FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  foregroundColor: colors.accent,
                  backgroundColor: colors.accentSoft,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                )
              : kgPlaybackButtonStyle(
                  context,
                  emphasized: true,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
          icon: loading
              ? KgBusyIndicator(size: 17, color: colors.textMuted)
              : Icon(failed ? Icons.refresh_rounded : Icons.play_arrow_rounded),
          label: Text(failed ? '重试' : '播放全部'),
        );
        if (wide) {
          return Row(
            children: [
              image,
              const SizedBox(width: KgSpacing.xl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [information, const SizedBox(height: 12), action],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            information,
            const SizedBox(height: 12),
            image,
            const SizedBox(height: 10),
            action,
          ],
        );
      },
    );
  }
}
