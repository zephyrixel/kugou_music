import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
import 'package:kgmusic/features/player/player_playback_controls.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/player_ui_harness.dart';

void main() {
  testWidgets(
    'media tracks paint no resting thumb but retain live adjustment',
    (tester) async {
      final handler = PlayerUiHandler();
      addTearDown(handler.close);
      await handler.setVolume(0.5);
      final seeks = <Duration>[];
      final surface = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKgTheme(brightness: Brightness.dark),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: surface,
                child: ColoredBox(
                  color: Colors.black,
                  child: SizedBox(
                    width: 260,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlaybackProgressBar(
                          durationStream: null,
                          positionStream: null,
                          initialDuration: const Duration(seconds: 100),
                          initialPosition: const Duration(seconds: 50),
                          initialBufferedPosition: const Duration(seconds: 75),
                          compactTrack: true,
                          onSeek: (value) async => seeks.add(value),
                        ),
                        PlayerVolumeSlider(handler: handler),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final progress = find.descendant(
        of: find.byType(PlaybackProgressBar),
        matching: find.byType(glass.GlassSlider),
      );
      final volume = find.descendant(
        of: find.byType(PlayerVolumeSlider),
        matching: find.byType(glass.GlassSlider),
      );
      final box = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(surface),
      );
      Future<Color> pixel(Finder slider, Offset delta) async {
        final point = box.globalToLocal(tester.getCenter(slider) + delta);
        return (await tester.runAsync(() async {
          final image = await box.toImage();
          try {
            final rgba = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final i = (point.dy.floor() * image.width + point.dx.floor()) * 4;
            return Color.fromARGB(
              rgba.getUint8(i + 3),
              rgba.getUint8(i),
              rgba.getUint8(i + 1),
              rgba.getUint8(i + 2),
            );
          } finally {
            image.dispose();
          }
        }))!;
      }

      const pillBand = Offset(0, -7);
      final restingProgress = await pixel(progress, pillBand);
      final restingVolume = await pixel(volume, pillBand);
      // The buffered-progress halo can tint pixels just outside the track,
      // but neither rail paints the bright thumb there until pressed.
      expect(restingProgress.r, lessThan(0.08));
      expect(restingVolume, Colors.black);
      for (final slider in [progress, volume]) {
        expect(await pixel(slider, const Offset(-20, 0)), isNot(Colors.black));
      }
      for (final (name, text) in [('播放进度', '0:50'), ('播放器音量', '50%')]) {
        final node = tester.getSemantics(find.bySemanticsLabel(name));
        expect(node.getSemanticsData().value, text);
        expect(
          node.getSemanticsData().hasAction(ui.SemanticsAction.increase),
          isTrue,
        );
      }

      final seekGesture = await tester.startGesture(tester.getCenter(progress));
      await tester.pump();
      expect((await pixel(progress, pillBand)).r, greaterThan(0.3));
      await seekGesture.moveBy(const Offset(44, 0));
      await tester.pump();
      await seekGesture.cancel();
      await tester.pumpAndSettle();
      expect(seeks, isEmpty);
      expect(await pixel(progress, pillBand), restingProgress);

      final volumeGesture = await tester.startGesture(tester.getCenter(volume));
      await tester.pump();
      expect((await pixel(volume, pillBand)).r, greaterThan(0.3));
      await volumeGesture.moveBy(const Offset(48, 0));
      await tester.pump();
      expect(handler.volume, greaterThan(0.5));
      await volumeGesture.up();
      await tester.pumpAndSettle();
      expect(await pixel(volume, pillBand), restingVolume);

      tester.widget<glass.GlassSlider>(progress).focusNode!.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(seeks, [const Duration(seconds: 60)]);
    },
  );
}
