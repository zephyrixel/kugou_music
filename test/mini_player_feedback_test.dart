import 'dart:ui' show SemanticsAction;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'dock press cancels and transport commands do not open the player',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      final dock = tester.getRect(find.byType(MiniPlayer));
      final press = await tester.startGesture(
        Offset(dock.left + 80, dock.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 180));
      await press.cancel();
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsNothing);

      await tester.tap(find.byTooltip('播放'));
      await tester.pumpAndSettle();
      expect(harness.handler.playCalls, 1);
      expect(find.byType(PlayerScreen), findsNothing);
      await tester.longPress(find.byTooltip('下一首'));
      await tester.pumpAndSettle();
      expect(find.text('播放队列'), findsOneWidget);
      expect(find.byType(PlayerScreen), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final open = find.bySemanticsLabel(RegExp('^打开播放器，'));
      expect(open, findsOneWidget);
      expect(
        tester
            .getSemantics(open)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      final region = tester.widget<FocusableActionDetector>(
        find.descendant(
          of: find.byKey(const ValueKey('mini-player-open')),
          matching: find.byType(FocusableActionDetector),
        ),
      );
      final focus = region.focusNode!;
      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
    },
  );

  testWidgets('rapid skips show one readable title without outgoing overlap', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create(
      songs: const [
        Song(id: 'a', title: '潮声', hashes: AudioHashes()),
        Song(id: 'b', title: '夜色', hashes: AudioHashes()),
        Song(id: 'c', title: '山行', hashes: AudioHashes()),
      ],
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: false));
    await tester.pumpAndSettle();
    harness.handler.selectSong(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 56));
    harness.handler.selectSong(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    Finder inDock(String title) => find.descendant(
      of: find.byType(MiniPlayer),
      matching: find.text(title),
    );
    final observed = [
      for (final title in ['潮声', '夜色', '山行'])
        if (inDock(title).evaluate().isNotEmpty) title,
    ];
    expect(observed, ['山行']);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a loading transport pauses without opening the full player', (
    tester,
  ) async {
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    harness.handler.playbackState.add(
      PlaybackState(processingState: AudioProcessingState.loading),
    );
    await tester.pumpWidget(harness.app());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('暂停'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PlayerScreen), findsNothing);
    expect(harness.handler.playCalls, 0);
    expect(harness.handler.pauseCalls, 1);
    harness.handler.playbackState.add(
      PlaybackState(processingState: AudioProcessingState.ready),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('播放'));
    await tester.pumpAndSettle();
    expect(harness.handler.playCalls, 1);
  });
}
