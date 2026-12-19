import 'dart:math' as math;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';

class DailyRecommendationHero extends StatelessWidget {
  const DailyRecommendationHero({
    super.key,
    required this.songs,
    required this.loading,
    required this.onSongTap,
    required this.failed,
    required this.onRetry,
  });

  final List<Song> songs;
  final bool loading;
  final bool failed;
  final ValueChanged<Song>? onSongTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const KgSectionHeader(
            title: '每日推荐',
            action: SizedBox.square(dimension: 48),
          ),
          if (failed)
            KgErrorView(
              compact: true,
              message: '暂时无法加载推荐',
              onRetry: () async => onRetry(),
            )
          else if (loading)
            Semantics(
              label: '正在加载推荐',
              child: Padding(
                padding: const EdgeInsets.only(top: KgSpacing.sm),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = _featuredCardSize(
                      context,
                      constraints.maxWidth,
                    );
                    return KgSkeleton(
                      width: size.width,
                      height: size.height,
                      radius: KgRadii.hero,
                    );
                  },
                ),
              ),
            )
          else
            const Text('暂无推荐'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KgSectionHeader(
          title: '每日推荐',
          action: KgGlassAction.icon(
            tooltip: '播放全部推荐',
            onPressed: onSongTap == null ? null : () => onSongTap!(songs.first),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ),
        const SizedBox(height: KgSpacing.sm),
        FeaturedSongShelf(
          songs: songs,
          scrollKey: 'daily-song',
          onSongTap: onSongTap,
        ),
      ],
    );
  }
}

/// A few real tracks with in-artwork names; no editorial metadata is inferred.
class FeaturedSongShelf extends StatelessWidget {
  const FeaturedSongShelf({
    super.key,
    required this.songs,
    required this.scrollKey,
    required this.onSongTap,
  });

  final List<Song> songs;
  final String scrollKey;
  final ValueChanged<Song>? onSongTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = _featuredCardSize(
        context,
        constraints.maxWidth,
        single: songs.length == 1,
      );
      return SizedBox(
        height: size.height,
        child: ListView.separated(
          key: PageStorageKey(scrollKey),
          scrollDirection: Axis.horizontal,
          itemCount: songs.length,
          itemBuilder: (context, index) {
            final song = songs[index];
            return SizedBox(
              width: size.width,
              child: _RecommendationCard(
                key: ValueKey('$scrollKey:${song.id}'),
                song: song,
                width: size.width,
                height: size.height,
                onTap: onSongTap == null ? null : () => onSongTap!(song),
              ),
            );
          },
          separatorBuilder: (_, _) => const SizedBox(width: KgSpacing.sm),
        ),
      );
    },
  );
}

Size _featuredCardSize(
  BuildContext context,
  double width, {
  bool single = false,
}) {
  final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
  final cardWidth = single
      ? math.min(width, 420.0)
      : math.min(252.0, width * (largeText ? 0.83 : 0.73));
  return Size(
    cardWidth,
    (cardWidth * 1.23).clamp(
      largeText ? 208.0 : 190.0,
      largeText ? 286.0 : 278.0,
    ),
  );
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    super.key,
    required this.song,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final Song song;
  final double width;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(KgRadii.hero),
      clipBehavior: Clip.antiAlias,
      child: ColoredBox(
        color: const Color(0xFF24232A),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SongArtwork(
              url: song.artworkUrl,
              cacheId: 'song:${song.id}',
              revealFirstFrame: true,
              size: width,
              displayHeight: height,
              radius: 0,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xEB16151B)],
                  stops: [0.20, 0.65],
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsets.all(KgSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (song.artist case final artist? when artist.isNotEmpty)
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFE5E3EA),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final action = onTap;
    if (action == null) return card;
    return GlassButton.custom(
      onTap: action,
      style: GlassButtonStyle.transparent,
      shape: const LiquidRoundedSuperellipse(borderRadius: KgRadii.hero),
      interactionScale: 1.025,
      stretch: 0.10,
      persistPressOnDrag: false,
      child: card,
    );
  }
}
