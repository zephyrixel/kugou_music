import 'package:kgmusic/core/models/search_emphasis.dart';
import 'package:kgmusic/core/widgets/search_match_label.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';

class PlaylistTile extends StatelessWidget {
  const PlaylistTile({
    super.key,
    required this.title,
    required this.cacheId,
    required this.onTap,
    this.artworkUrl,
    this.subtitle,
    this.badge,
    this.enabled = true,
    this.trailing,
    this.highlights,
  });

  final String title;
  final String? subtitle;
  final String? artworkUrl;
  final String cacheId;
  final String? badge;
  final VoidCallback onTap;
  final bool enabled;
  final Widget? trailing;
  final SearchRowHighlights? highlights;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(KgRadii.medium),
    child: KgGlassRow(
      minimumHeight: 76,

      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

      onTap: enabled ? onTap : null,
      leading: Hero(
        tag: 'playlist-artwork:$cacheId',
        child: SongArtwork(
          url: artworkUrl,
          cacheId: cacheId,
          size: 56,
          radius: 12,
        ),
      ),
      title: searchMatchLabel(
        title,
        matches: highlights?.title ?? const [],
        style: TextStyle(
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w500,
          color: enabled
              ? KgColors.of(context).textPrimary
              : KgColors.of(context).disabled,
        ),
      ),
      subtitle: subtitle == null && badge == null
          ? null
          : searchMatchLabel(
              [?badge, ?subtitle].join(' · '),
              matches: highlights?.subtitle ?? const [],
              matchColor: enabled ? KgColors.of(context).textPrimary : null,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: enabled
                    ? KgColors.of(context).textMuted
                    : KgColors.of(context).disabled,
              ),
            ),
      trailing:
          trailing ??
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: enabled
                ? KgColors.of(context).textMuted
                : KgColors.of(context).disabled,
          ),
    ),
  );
}
