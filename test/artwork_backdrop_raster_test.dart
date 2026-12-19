import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/widgets/artwork_backdrop.dart';

void main() {
  testWidgets('offscreen backdrop matches live pixels at native resolution', (
    tester,
  ) async {
    final source = _artwork();
    addTearDown(source.dispose);
    final provider = _ArtworkFixture(source);
    addTearDown(provider.evict);
    const base = Color(0xFF241D31);
    final boundaryKey = GlobalKey();
    for (final (size, ratio) in [
      (const Size(172, 236), 1.0),
      (const Size(240, 146), 3.0),
    ]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox.fromSize(
                size: size,
                child: ArtworkBackdrop(image: provider, base: base),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RawImage), findsOneWidget);
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);

      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final result = (await tester.runAsync(() async {
        final retained = await ArtworkBackdrop.rasterize(
          image: source,
          base: base,
          size: size,
          pixelRatio: ratio,
        );
        final live = await boundary.toImage(pixelRatio: ratio);
        try {
          return (
            live: await _pixels(live),
            retained: await _pixels(retained),
            width: retained.width,
            height: retained.height,
          );
        } finally {
          live.dispose();
          retained.dispose();
        }
      }))!;
      expect(result.width, (size.width * ratio).ceil());
      expect(result.height, (size.height * ratio).ceil());
      expect(result.retained, orderedEquals(result.live));
    }
  });
}

Future<Uint8List> _pixels(ui.Image image) async => (await image.toByteData(
  format: ui.ImageByteFormat.rawRgba,
))!.buffer.asUint8List();

ui.Image _artwork() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint();
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 170, 80),
    paint..color = const Color(0xFFB32860),
  );
  canvas.drawRect(
    const Rect.fromLTWH(170, 0, 181, 80),
    paint..color = const Color(0xC0223ABA),
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 80, 351, 117),
    paint..color = const Color(0xFFEFC40F),
  );
  canvas.drawCircle(
    const Offset(158, 121),
    72,
    paint..color = const Color(0xEA0E7245),
  );
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(351, 197);
  } finally {
    picture.dispose();
  }
}

class _ArtworkFixture extends ImageProvider<_ArtworkFixture> {
  const _ArtworkFixture(this.image);

  final ui.Image image;

  @override
  Future<_ArtworkFixture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _ArtworkFixture key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    SynchronousFuture(ImageInfo(image: image.clone())),
  );
}
