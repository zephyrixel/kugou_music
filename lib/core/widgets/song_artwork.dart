import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/cache/artwork_cache.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/artwork_first_frame.dart';

class SongArtwork extends StatelessWidget {
  const SongArtwork({
    super.key,
    this.url,
    this.cacheId,
    this.size = 48,
    this.displayHeight,
    this.radius = KgRadii.medium,
    this.decodePixelSize,
    this.filterQuality = FilterQuality.low,
    this.placeholderIcon = Icons.album_outlined,
    this.revealFirstFrame = false,
  });

  final String? url;
  final String? cacheId;
  final double size;
  final double? displayHeight;
  final double radius;

  /// Overrides the decoded texture size without changing layout dimensions.
  final int? decodePixelSize;
  final FilterQuality filterQuality;
  final IconData placeholderIcon;
  final bool revealFirstFrame;

  int _requestedSize(BuildContext context) =>
      decodePixelSize?.clamp(64, 1080) ??
      (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(240, 1080);

  /// Also used by the playlist hero backdrop. Both consumers resolve the
  /// same provider key, so Flutter shares the downloaded/decoded image.
  ImageProvider<Object>? resolveImage(BuildContext context) {
    final requested = _requestedSize(context);
    final localUri = Uri.tryParse(url ?? '');
    if (localUri?.scheme == 'file') {
      return ResizeImage.resizeIfNeeded(
        requested,
        null,
        FileImage(File.fromUri(localUri!)),
      );
    }
    final pixel = ArtworkCacheService.snapPixelSize(requested);
    final imageUrl = normalizeArtworkUrl(url, size: pixel);
    if (imageUrl == null) return null;
    final cache = ArtworkCacheService.instance;
    return ResizeImage.resizeIfNeeded(
      requested,
      null,
      CachedNetworkImageProvider(
        imageUrl,
        cacheKey: cache.cacheKey(
          url: imageUrl,
          cacheId: cacheId,
          pixelSize: pixel,
        ),
        cacheManager: cache.manager,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: displayHeight ?? size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            KgColors.of(context).elevatedHigh,
            KgColors.of(context).surface,
          ],
        ),
      ),
      child: Icon(
        placeholderIcon,
        size: (size * 0.36).clamp(16, 40),
        color: KgColors.of(context).textMuted,
      ),
    );
    if (revealFirstFrame) {
      final source = resolveImage(context);
      return source == null
          ? _frame(context, placeholder)
          : _reveal(context, source, placeholder);
    }
    final requestedSize = _requestedSize(context);
    // Snap before the size reaches either the URL template or the cache key so
    // every call site for one cover shares a single download and disk entry.
    final pixelSize = ArtworkCacheService.snapPixelSize(requestedSize);
    final imageUrl = normalizeArtworkUrl(url, size: pixelSize);
    final localUri = Uri.tryParse(url ?? '');
    if (localUri?.scheme == 'file') {
      final file = File.fromUri(localUri!);
      return _frame(
        context,
        Image.file(
          file,
          width: size,
          height: displayHeight ?? size,
          fit: BoxFit.cover,
          // The player rewrites artUri to the 720px prefetch file, so without
          // this the mini player and backdrop decode it at full resolution.
          cacheWidth: requestedSize,
          filterQuality: filterQuality,
          errorBuilder: (_, _, _) => placeholder,
        ),
      );
    }
    if (imageUrl == null) return _frame(context, placeholder);
    final cache = ArtworkCacheService.instance;
    final cacheKey = cache.cacheKey(
      url: imageUrl,
      cacheId: cacheId,
      pixelSize: pixelSize,
    );
    return _frame(
      context,
      CachedNetworkImage(
        key: ValueKey(cacheKey),
        imageUrl: imageUrl,
        width: size,
        height: displayHeight ?? size,
        fit: BoxFit.cover,
        cacheManager: cache.manager,
        cacheKey: cacheKey,
        // Memory-only resize. maxWidth/HeightDiskCache would store a second,
        // PNG re-encoded copy per size against the object-count cap.
        memCacheWidth: requestedSize,
        filterQuality: filterQuality,
        fadeInDuration: KgMotion.resolve(context, KgMotion.medium),
        fadeOutDuration: KgMotion.resolve(context, KgMotion.fast),
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      ),
    );
  }

  Widget _reveal(
    BuildContext context,
    ImageProvider<Object> source,
    Widget placeholder,
  ) => _frame(
    context,
    SizedBox(
      width: size,
      height: displayHeight ?? size,
      child: ArtworkFirstFrame(
        source: source,
        placeholder: placeholder,
        filterQuality: filterQuality,
      ),
    ),
  );

  Widget _frame(BuildContext context, Widget child) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: KgColors.of(context).borderSubtle),
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: child),
  );
}
