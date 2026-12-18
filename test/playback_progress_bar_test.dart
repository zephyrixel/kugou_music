import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
import 'package:kgmusic/features/player/seek_lens_track.dart';

void main() {
  testWidgets('dragging the progress bar seeks only once on release', (
    tester,
  ) async {
    var seekCount = 0;
    Duration? soughtPosition;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaybackProgressBar(
            durationStream: Stream.value(const Duration(seconds: 10)),
            positionStream: Stream.value(const Duration(seconds: 2)),
            onSeek: (position) async {
              seekCount += 1;
              soughtPosition = position;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChangeStart!(2000);
    slider.onChanged!(3000);
    slider.onChanged!(5000);
    slider.onChanged!(7500);

    expect(seekCount, 0);
    slider.onChangeEnd!(7500);
    await tester.pump();

    expect(seekCount, 1);
    expect(soughtPosition, const Duration(milliseconds: 7500));
  });

  testWidgets('compact seek track bends only while active and seeks once', (
    tester,
  ) async {
    var seekCount = 0;
    final canvas = GlobalKey();
    final reduce = ValueNotifier(false);
    addTearDown(reduce.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: ValueListenableBuilder(
              valueListenable: reduce,
              builder: (context, reduced, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: RepaintBoundary(key: canvas, child: child),
              ),
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  width: 240,
                  child: PlaybackProgressBar(
                    durationStream: null,
                    positionStream: null,
                    initialDuration: const Duration(seconds: 100),
                    initialPosition: const Duration(seconds: 50),
                    initialBufferedPosition: const Duration(seconds: 75),
                    compactTrack: true,
                    onSeek: (_) async => seekCount++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final slider = find.byType(Slider);
    final center = tester.getCenter(slider);
    final sample = center - tester.getTopLeft(find.byKey(canvas));
    Future<int> redAt(int dx, int dy) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(canvas),
      );
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final red = bytes.getUint8(
          4 * ((sample.dy.round() + dy) * image.width + sample.dx.round() + dx),
        );
        image.dispose();
        return red;
      }))!;
    }

    final rest = await redAt(-5, -5);
    expect(rest, 255);
    final finger = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final track = SliderTheme.of(tester.element(slider)).trackShape!;
    expect(track, isA<SeekLensTrack>());
    expect((track as SeekLensTrack).lift, 1);
    expect(await redAt(-5, -5), lessThan(80));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(seekCount, 0);
    await finger.up();
    await tester.pumpAndSettle();
    expect(seekCount, 1);
    expect(await redAt(-5, -5), rest);

    reduce.value = true;
    await tester.pump();
    final still = await tester.startGesture(center);
    await tester.pump();
    expect(
      (SliderTheme.of(tester.element(slider)).trackShape! as SeekLensTrack)
          .lift,
      0,
    );
    expect(await redAt(-5, -5), rest);
    await still.up();
    await tester.pumpAndSettle();
    expect(seekCount, 2);
  });

  testWidgets('uses the current playback snapshot on the first frame', (
    tester,
  ) async {
    final durationController = StreamController<Duration?>();
    final positionController = StreamController<Duration>();
    final bufferedController = StreamController<Duration>();
    addTearDown(() async {
      await durationController.close();
      await positionController.close();
      await bufferedController.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaybackProgressBar(
            durationStream: durationController.stream,
            positionStream: positionController.stream,
            bufferedPositionStream: bufferedController.stream,
            initialDuration: const Duration(seconds: 100),
            initialPosition: const Duration(seconds: 25),
            initialBufferedPosition: const Duration(seconds: 40),
            onSeek: (_) async {},
          ),
        ),
      ),
    );

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.max, 100000);
    expect(slider.value, 25000);
    expect(slider.onChanged, isNotNull);

    expect(slider.secondaryTrackValue, 40000);
    expect(find.text('0:25'), findsOneWidget);
    expect(find.text('1:40'), findsOneWidget);
  });
}
