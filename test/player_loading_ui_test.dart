import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_backdrop.dart';
import 'package:kgmusic/features/player/player_playback_controls.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'first source preparation opens a neutral player before media commit',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      final handler = harness.handler;
      handler.mediaItem.add(null);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsNothing);

      handler.setSourcePreparing(true);
      await tester.pumpAndSettle();
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(
        tester.getSize(find.byType(MiniPlayer)).height,
        closeTo(KgNavigation.miniPlayerHeight, 1),
      );
      expect(find.text('正在加载…'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mini-player-open')));
      await tester.pumpAndSettle();

      final screen = find.byType(PlayerScreen);
      expect(screen, findsOneWidget);
      Finder inside(Finder target) =>
          find.descendant(of: screen, matching: target);
      final button = inside(find.byType(PlayerPlayPauseButton));
      expect(inside(find.text('正在加载…')), findsOneWidget);
      expect(inside(find.byIcon(CupertinoIcons.play_fill)), findsOneWidget);
      expect(inside(find.byType(CircularProgressIndicator)), findsNothing);
      expect(
        tester
            .widget<KgGlassAction>(
              find.descendant(of: button, matching: find.byType(KgGlassAction)),
            )
            .onPressed,
        isNull,
      );
      final initialPosition = tester.getCenter(button);
      final backdrop = inside(find.byType(PlayerBackdrop));
      final pendingBackdrop = tester.element(backdrop);
      final pendingControl = tester.element(button);

      // No album art is necessary to enable real transport and seeking.
      handler.selectSong(0);
      handler.setSourcePreparing(false);
      handler.playbackState.add(
        PlaybackState(
          playing: true,
          processingState: AudioProcessingState.ready,
        ),
      );
      // Sample scheduled frames rather than waiting on possible ambient ticks.
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(inside(find.text('测试歌曲')), findsOneWidget);
      expect(tester.element(backdrop), same(pendingBackdrop));
      expect(tester.element(button), same(pendingControl));
      expect(inside(find.byIcon(CupertinoIcons.pause_fill)), findsOneWidget);
      expect(tester.getCenter(button).dy, closeTo(initialPosition.dy, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('buffering preserves a stable, operable pause glyph', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    final handler = harness.handler;
    handler.playbackState.add(
      PlaybackState(playing: true, processingState: AudioProcessingState.ready),
    );
    await tester.pumpWidget(harness.app(reduceMotion: true, textScale: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    final screen = find.byType(PlayerScreen);
    Finder inside(Finder target) =>
        find.descendant(of: screen, matching: target);
    final button = inside(find.byType(PlayerPlayPauseButton));
    final original = tester.getRect(button);
    handler.setSourcePreparing(true);
    await tester.pump();
    expect(inside(find.text('测试歌曲')), findsOneWidget);
    expect(inside(find.text('正在加载…')), findsNothing);
    handler.setSourcePreparing(false);

    handler.playbackState.add(
      PlaybackState(
        playing: true,
        processingState: AudioProcessingState.buffering,
      ),
    );
    await tester.pumpAndSettle();
    expect(inside(find.text('正在缓冲')), findsOneWidget);
    expect(inside(find.byIcon(CupertinoIcons.pause_fill)), findsOneWidget);
    expect(inside(find.byType(CircularProgressIndicator)), findsNothing);
    expect(tester.getRect(button), original);
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(handler.pauseCalls, 1);
    handler.playbackState.add(
      PlaybackState(processingState: AudioProcessingState.ready),
    );
    await tester.pumpAndSettle();
    expect(inside(find.text('正在缓冲')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
