import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// An opaque, complete backdrop frame. Compositing whole frames means the
/// incoming artwork cannot briefly reveal the black route behind the player.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({
    super.key,
    required this.image,
    required this.base,
    this.opacity = _defaultOpacity,
    this.scrim = _defaultScrim,
    this.blurSigma = _defaultBlurSigma,
  });

  static const _defaultOpacity = 0.82;
  static const _defaultScrim = 0.52;
  static const _defaultBlurSigma = 42.0;
  static const _imageScale = 1.16;
  static const _imageFit = BoxFit.cover;
  static const _sampling = FilterQuality.medium;

  static ui.ImageFilter _blur(double sigma) =>
      ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);

  static LinearGradient _shade(double scrim) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.black.withValues(alpha: scrim * 0.62),
      Colors.black.withValues(alpha: scrim),
    ],
  );

  /// Rasterizes the default player backdrop at its actual device pixel ratio.
  /// The caller owns the returned image and retains ownership of [image].
  static Future<ui.Image> rasterize({
    required ui.Image image,
    required Color base,
    required Size size,
    required double pixelRatio,
  }) async {
    if (!size.isFinite || size.isEmpty) {
      throw ArgumentError.value(
        size,
        'size',
        'Expected a finite positive size',
      );
    }
    if (!pixelRatio.isFinite || pixelRatio <= 0) {
      throw ArgumentError.value(
        pixelRatio,
        'pixelRatio',
        'Expected a finite positive ratio',
      );
    }

    final rect = Offset.zero & size;
    final builder = ui.SceneBuilder();
    final pictures = <ui.Picture>[];
    final layers = <ui.EngineLayer>[];
    ui.Scene? scene;

    void draw(void Function(Canvas) paint) {
      final recorder = ui.PictureRecorder();
      try {
        paint(Canvas(recorder));
      } finally {
        pictures.add(recorder.endRecording());
      }
      builder.addPicture(Offset.zero, pictures.last);
    }

    try {
      layers.add(
        builder.pushTransform(
          Matrix4.diagonal3Values(pixelRatio, pixelRatio, 1).storage,
        ),
      );
      draw((canvas) => canvas.drawRect(rect, Paint()..color = base));
      layers.add(builder.pushOpacity((_defaultOpacity * 255).round()));
      layers.add(builder.pushImageFilter(_blur(_defaultBlurSigma)));
      final centerScale = Matrix4.identity()
        ..translateByDouble(rect.center.dx, rect.center.dy, 0, 1)
        ..scaleByDouble(_imageScale, _imageScale, 1, 1)
        ..translateByDouble(-rect.center.dx, -rect.center.dy, 0, 1);
      layers.add(builder.pushTransform(centerScale.storage));
      draw(
        (canvas) => paintImage(
          canvas: canvas,
          rect: rect,
          image: image,
          fit: _imageFit,
          filterQuality: _sampling,
        ),
      );
      builder.pop();
      builder.pop();
      builder.pop();
      draw(
        (canvas) => canvas.drawRect(
          rect,
          Paint()..shader = _shade(_defaultScrim).createShader(rect),
        ),
      );
      builder.pop();
      scene = builder.build();
      return await scene.toImage(
        (size.width * pixelRatio).ceil(),
        (size.height * pixelRatio).ceil(),
      );
    } finally {
      scene?.dispose();
      for (final layer in layers.reversed) {
        layer.dispose();
      }
      for (final picture in pictures) {
        picture.dispose();
      }
    }
  }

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
                imageFilter: _blur(blurSigma),
                child: Transform.scale(
                  scale: _imageScale,
                  child: Image(
                    image: image,
                    fit: _imageFit,
                    excludeFromSemantics: true,
                    filterQuality: _sampling,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            DecoratedBox(decoration: BoxDecoration(gradient: _shade(scrim))),
          ],
        ],
      ),
    );
  }
}
