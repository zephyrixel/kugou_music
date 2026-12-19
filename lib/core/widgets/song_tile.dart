import 'package:kgmusic/core/models/search_emphasis.dart';
import 'package:kgmusic/core/widgets/search_match_label.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';

enum SongTileVariant { artwork, indexed, compact }

enum SongTilePlayback { none, paused, playing }

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.index,
    this.trailing,
    this.variant,
    this.revealArtwork = false,
    this.highlights,
    this.playback = SongTilePlayback.none,
  });

  final Song song;
  final VoidCallback onTap;
  final int? index;
  final Widget? trailing;
  final SongTileVariant? variant;
  final bool revealArtwork;
  final SearchRowHighlights? highlights;
  final SongTilePlayback playback;

  @override
  Widget build(BuildContext context) {
    final style =
        variant ??
        (index == null ? SongTileVariant.artwork : SongTileVariant.indexed);
    assert(style != SongTileVariant.indexed || index != null);
    final current = playback != SongTilePlayback.none;
    final colors = KgColors.of(context);
    return Semantics(
      selected: current,
      value: current
          ? (playback == SongTilePlayback.playing ? '正在播放' : '已暂停')
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KgSpacing.xs),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(KgRadii.medium),
          child: ColoredBox(
            color: current ? colors.selected : const Color(0x00000000),
            child: KgGlassRow(
              minimumHeight: style == SongTileVariant.compact ? 64 : 72,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: KgSpacing.sm,
                vertical: 6,
              ),
              onTap: onTap,
              leading: switch (style) {
                SongTileVariant.artwork => SongArtwork(
                  url: song.artworkUrl,
                  cacheId: 'song:${song.id}',
                  revealFirstFrame: revealArtwork,
                ),
                SongTileVariant.indexed => SizedBox(
                  width: 32,
                  child: current
                      ? Icon(
                          playback == SongTilePlayback.playing
                              ? Icons.graphic_eq_rounded
                              : Icons.pause_rounded,
                          size: 20,
                          color: KgColors.of(context).accent,
                        )
                      : Text(
                          index.toString(),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: KgColors.of(context).textMuted,
                                fontWeight: FontWeight.w400,
                              ),
                        ),
                ),
                SongTileVariant.compact => null,
              },
              title: searchMatchLabel(
                song.title,
                matches: highlights?.title ?? const [],
                style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
              subtitle: searchMatchLabel(
                '${song.artistLabel}${song.album == null ? '' : ' · ${song.album}'}',
                matches: highlights?.subtitle ?? const [],
                matchColor: colors.textPrimary,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: KgColors.of(context).textMuted,
                ),
              ),
              trailing:
                  trailing ??
                  (song.durationSecs == null
                      ? null
                      : Text(
                          formatDuration(Duration(seconds: song.durationSecs!)),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        )),
            ),
          ),
        ),
      ),
    );
  }
}
