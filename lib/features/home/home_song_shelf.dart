import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/core/widgets/song_tile_actions.dart';

class HomeSongShelf extends StatelessWidget {
  const HomeSongShelf({
    super.key,
    required this.title,
    required this.songs,
    required this.onSongTap,
    required this.scrollKey,
    this.subtitle,
    this.onPlayAll,
  });

  final String title;
  final String? subtitle;
  final List<Song> songs;
  final ValueChanged<Song> onSongTap;
  final String scrollKey;
  final VoidCallback? onPlayAll;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cardWidth = constraints.maxWidth >= KgBreakpoints.mediumWidth
          ? 164.0
          : 142.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KgSectionHeader(
            title: title,
            subtitle: subtitle,
            action: onPlayAll == null
                ? null
                : KgGlassAction.icon(
                    tooltip: '播放全部',
                    onPressed: onPlayAll,
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
          ),
          const SizedBox(height: KgSpacing.md),
          SizedBox(
            height: _shelfHeight(context, cardWidth),
            child: ListView.separated(
              key: PageStorageKey('home-song-shelf:$scrollKey'),
              scrollDirection: Axis.horizontal,
              reverse: Directionality.of(context) == TextDirection.rtl,
              itemCount: songs.length,
              separatorBuilder: (_, _) => const SizedBox(width: KgSpacing.sm),
              itemBuilder: (context, index) => _HomeSongCard(
                song: songs[index],
                width: cardWidth,
                onTap: () => onSongTap(songs[index]),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class HomeSongShelfSkeleton extends StatelessWidget {
  const HomeSongShelfSkeleton({super.key, this.title});

  final String? title;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final cardWidth = constraints.maxWidth >= KgBreakpoints.mediumWidth
          ? 164.0
          : 142.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title case final name?)
            KgSectionHeader(
              title: name,
              action: const SizedBox.square(dimension: 48),
            )
          else
            const KgSkeleton(width: 180, height: 24, radius: KgRadii.small),
          const SizedBox(height: KgSpacing.md),
          SizedBox(
            height: _shelfHeight(context, cardWidth),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              reverse: Directionality.of(context) == TextDirection.rtl,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: KgSpacing.sm),
              itemBuilder: (_, _) => SizedBox(
                width: cardWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KgSkeleton(
                      width: cardWidth,
                      height: cardWidth,
                      radius: KgRadii.medium,
                    ),
                    const SizedBox(height: 8),
                    KgSkeleton(
                      width: cardWidth * 0.78,
                      height: 14,
                      radius: KgRadii.small,
                    ),
                    const SizedBox(height: 7),
                    KgSkeleton(
                      width: cardWidth * 0.45,
                      height: 10,
                      radius: KgRadii.small,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _HomeSongCard extends StatelessWidget {
  const _HomeSongCard({
    required this.song,
    required this.width,
    required this.onTap,
  });

  final Song song;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SongTileActions.artwork(
          key: ValueKey('home-song:${song.id}'),
          song: song,
          artworkRadius: KgRadii.medium,
          onArtworkTap: onTap,
          artwork: SongArtwork(
            url: song.artworkUrl,
            cacheId: 'song:${song.id}',
            revealFirstFrame: true,
            size: width,
            radius: 0,
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onTap,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    song.artistLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: KgColors.of(context).textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// Reserve space for scaled labels without constraining the page text scale.
double _shelfHeight(BuildContext context, double coverSize) {
  final scaler = MediaQuery.textScalerOf(context);
  return coverSize + 12 + scaler.scale(14) * 1.5 + scaler.scale(12) * 1.4;
}
