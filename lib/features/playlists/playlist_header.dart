import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_animated_size.dart';
import 'package:kgmusic/core/widgets/artwork_first_frame.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';

class PlaylistHeader extends StatelessWidget {
  const PlaylistHeader({
    super.key,
    required this.title,
    required this.artwork,
    required this.cacheId,
    required this.count,
    this.subtitle,
    this.description,
    this.titlePaintKey,
  });

  final String title;

  /// Enables the enclosing pinned toolbar to own the accessible title and
  /// anchor its visual handoff to the actual layout of this heading.
  final Key? titlePaintKey;
  final String? subtitle;
  final String? description;
  final String? artwork;
  final String cacheId;
  final int count;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth >= 660 &&
          MediaQuery.textScalerOf(context).scale(14) <= 21;
      final edge = wide ? 210.0 : (constraints.maxWidth - 40).clamp(0.0, 252.0);
      final art = SongArtwork(
        url: artwork,
        cacheId: cacheId,
        size: edge,
        radius: 12,
        revealFirstFrame: true,
      );
      final cover = Hero(tag: 'playlist-artwork:$cacheId', child: art);
      final colors = KgColors.of(context);
      final background = colors.background;
      final details = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Semantics(
            header: titlePaintKey == null,
            excludeSemantics: titlePaintKey != null,
            child: Text(
              key: titlePaintKey,
              title,
              textAlign: wide ? TextAlign.start : TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          if (subtitle?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: wide ? TextAlign.start : TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: KgColors.of(context).textMuted,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '$count 首歌曲',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      );
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!wide) ...[
            Center(child: cover),
            const SizedBox(height: 18),
            Center(child: details),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                cover,
                const SizedBox(width: 20),
                Expanded(child: details),
              ],
            ),
          if (description?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 16),
            _PlaylistDescription(description!),
          ],
        ],
      );
      final source = MediaQuery.highContrastOf(context)
          ? null
          : art.resolveImage(context);
      return ColoredBox(
        color: background,
        child: Stack(
          children: [
            if (source != null)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: edge + 160),
                    child: _PlaylistAmbient(source: source, base: background),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: constraints.hasBoundedHeight
                  ? SingleChildScrollView(child: content)
                  : content,
            ),
          ],
        ),
      );
    },
  );
}

// This samples the exact cover the hero already decodes, rather than running
// a second asynchronous palette pipeline. The image is decorative: missing
// art, late images and route replacement cannot change the layout or the text.
class _PlaylistAmbient extends StatelessWidget {
  const _PlaylistAmbient({required this.source, required this.base});

  final ImageProvider<Object> source;
  final Color base;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: dark ? 0.20 : 0.11,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                child: Transform.scale(
                  scale: 1.18,
                  child: ArtworkFirstFrame(
                    source: source,
                    placeholder: const SizedBox.expand(),
                    filterQuality: FilterQuality.low,
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.40, 1],
                  colors: [
                    base.withValues(alpha: 0.38),
                    base.withValues(alpha: 0),
                    base,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistDescription extends StatefulWidget {
  const _PlaylistDescription(this.text);
  final String text;

  @override
  State<_PlaylistDescription> createState() => _PlaylistDescriptionState();
}

class _PlaylistDescriptionState extends State<_PlaylistDescription> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = TextStyle(
        fontSize: 13,
        color: KgColors.of(context).textMuted,
        height: 1.6,
      );
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 2,
      )..layout(maxWidth: constraints.maxWidth);
      final overflows = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KgAnimatedSize(
            duration: KgMotion.resolve(context, KgMotion.medium),
            alignment: Alignment.topLeft,
            child: Text(
              widget.text,
              maxLines: _expanded ? null : 2,
              overflow: _expanded ? null : TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (overflows)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: KgColors.of(context).textMuted,
              ),
              child: Text(_expanded ? '收起简介' : '展开简介'),
            ),
        ],
      );
    },
  );
}
