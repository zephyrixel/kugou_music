import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// An opaque, complete backdrop frame. Compositing whole frames means the
/// incoming artwork cannot briefly reveal the black route behind the player.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({
    super.key,
    required this.image,
    required this.base,
    this.opacity = 0.82,
    this.scrim = 0.52,
    this.blurSigma = 42,
  });

  final ImageProvider<Object>? image;
  final Color base;
  final double opacity;
  final double scrim;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    return ColoredBox(
      color: base,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null) ...[
            Opacity(
              opacity: opacity,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: Transform.scale(
                  scale: 1.16,
                  child: Image(
                    image: image,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: scrim * 0.62),
                    Colors.black.withValues(alpha: scrim),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
