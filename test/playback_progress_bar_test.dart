import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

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

    final slider = tester.widget<glass.GlassSlider>(
      find.byType(glass.GlassSlider),
    );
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

  testWidgets('compact progress supports pointer seek with reduced motion', (
    tester,
  ) async {
    final seeks = <Duration>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: PlaybackProgressBar(
                durationStream: null,
                positionStream: null,
                initialDuration: const Duration(seconds: 100),
                initialPosition: const Duration(seconds: 50),
                compactTrack: true,
                onSeek: (value) async => seeks.add(value),
              ),
            ),
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(glass.GlassSlider));
    final cancelled = await tester.startGesture(center);
    await cancelled.moveBy(const Offset(-50, 0));
    await tester.pump();
    await cancelled.cancel();
    await tester.pumpAndSettle();
    expect(seeks, isEmpty);

    final finger = await tester.startGesture(center);
    await finger.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(seeks, isEmpty);
    await finger.up();
    await tester.pumpAndSettle();
    expect(seeks, hasLength(1));
    expect(seeks.single.inSeconds, greaterThan(50));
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

    final slider = tester.widget<glass.GlassSlider>(
      find.byType(glass.GlassSlider),
    );
    expect(slider.max, 100000);
    expect(slider.value, 25000);
    expect(slider.onChanged, isNotNull);

    expect(
      tester
          .widget<glass.GlassProgressIndicator>(
            find.byType(glass.GlassProgressIndicator),
          )
          .value,
      0.4,
    );
    expect(find.text('0:25'), findsOneWidget);
    expect(find.text('1:40'), findsOneWidget);
  });
}
