import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ControlledArtwork extends ImageProvider<ControlledArtwork> {
  ControlledArtwork(this.color);
  final Color color;
  final _decoded = Completer<ImageInfo>();

  @override
  Future<ControlledArtwork> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ControlledArtwork key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_decoded.future);

  void complete() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(color, BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(2, 2);
    picture.dispose();
    _decoded.complete(ImageInfo(image: image));
  }

  void fail() => _decoded.completeError(StateError('No decoded cover'));
}
