import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';

import 'support/controlled_artwork.dart';

void main() {
  late PlayerArtworkFrames painted;

  Widget surface(
    ImageProvider<Object>? source, {
    bool reduced = false,
    Key? boundary,
  }) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: RepaintBoundary(
      key: boundary,
      child: PlayerArtworkReady(
        source: source,
        builder: (context, frames) {
          painted = frames;
          return frames.paint(
            (image) => ColoredBox(
              color:
                  (image as ControlledArtwork?)?.color ??
                  const Color(0xFF303033),
              child: const SizedBox.expand(),
            ),
            opaque: true,
          );
        },
      ),
    ),
  );

  testWidgets('neutral stays until a decoded frame and fades without a dip', (
    tester,
  ) async {
    final source = ControlledArtwork(const Color(0xFF80A0C0));
    final boundary = GlobalKey();
    await tester.pumpWidget(surface(null, boundary: boundary));
    final initial = await _sample(tester, boundary);
    await tester.pumpWidget(surface(source, boundary: boundary));
    await tester.pump(const Duration(milliseconds: 400));
    expect(painted.shown, isNull);
    expect(painted.transitioning, isFalse);
    expect(await _sample(tester, boundary), initial);

    source.complete();
    await tester.pump();
    await tester.pump();
    expect(painted.shown, same(source));
    expect(painted.transitioning, isTrue);
    final values = <int>[];
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 36));
      values.add((await _sample(tester, boundary)).b);
    }
    await tester.pumpAndSettle();
    expect(painted.transitioning, isFalse);
    expect(values.toSet().length, greaterThan(3));
    expect(values, orderedEquals([...values]..sort()));
    expect(values.first, greaterThan(initial.b));
    expect(await _sample(tester, boundary), (r: 128, g: 160, b: 192));
  });

  testWidgets('superseded frames cannot replace the visible or queued cover', (
    tester,
  ) async {
    final a = ControlledArtwork(Colors.red);
    final obsolete = ControlledArtwork(Colors.orange);
    final b = ControlledArtwork(Colors.green);
    final c = ControlledArtwork(Colors.blue);
    await tester.pumpWidget(surface(a));
    a.complete();
    await tester.pumpAndSettle();
    expect(painted.shown, same(a));

    await tester.pumpWidget(surface(obsolete));
    await tester.pumpWidget(surface(b));
    obsolete.complete();
    await tester.pump();
    expect(painted.shown, same(a));

    b.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    expect(painted.shown, same(b));
    expect(painted.outgoing, same(a));
    final atRetarget = painted.reveal.value;
    await tester.pumpWidget(surface(c));
    c.complete();
    await tester.pump();
    expect(painted.shown, same(b));
    expect(painted.reveal.value, greaterThanOrEqualTo(atRetarget));
    await tester.pumpAndSettle();
    expect(painted.shown, same(c));
    expect(painted.outgoing, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an already-decoded cover is ready on the first route frame', (
    tester,
  ) async {
    final source = ControlledArtwork(Colors.red);
    await tester.pumpWidget(surface(source));
    source.complete();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(surface(source));
    expect(painted.shown, same(source));
    expect(painted.transitioning, isFalse);
  });

  testWidgets(
    'reduced motion uses ready art immediately, errors return to neutral',
    (tester) async {
      final a = ControlledArtwork(Colors.red);
      final failed = ControlledArtwork(Colors.orange);
      await tester.pumpWidget(surface(a, reduced: true));
      a.complete();
      await tester.pump();
      await tester.pump();
      expect(painted.shown, same(a));
      expect(painted.transitioning, isFalse);

      await tester.pumpWidget(surface(failed, reduced: true));
      expect(painted.shown, same(a));
      failed.fail();
      await tester.pump();
      await tester.pump();
      expect(painted.shown, isNull);
      expect(painted.transitioning, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<({int r, int g, int b})> _sample(WidgetTester tester, Key key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final sample = await tester.runAsync(() async {
    final image = boundary.toImageSync(pixelRatio: 0.05);
    try {
      final rgba = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final i = (image.width * (image.height ~/ 2) + image.width ~/ 2) * 4;
      return (
        r: rgba.getUint8(i),
        g: rgba.getUint8(i + 1),
        b: rgba.getUint8(i + 2),
      );
    } finally {
      image.dispose();
    }
  });
  return sample!;
}
