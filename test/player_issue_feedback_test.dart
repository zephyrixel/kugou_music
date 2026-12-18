import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('failed first source is visible and retryable above the dock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final handler = app.handler;
    handler.mediaItem.add(null);
    await tester.pumpWidget(app.app(textScale: 2));
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('retry-playback-issue'));
    expect(retry, findsNothing);
    handler.setPlaybackIssue(
      PlaybackIssue(PlaybackIssueKind.startFailed, handler.songs.first),
    );
    await tester.pumpAndSettle();
    expect(find.text('播放未能开始').hitTestable(), findsOneWidget);
    expect(retry.hitTestable(), findsOneWidget);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(handler.issueRetries, 1);
    expect(retry, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'same issue survives expanding and can be resolved in the player',
    (tester) async {
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      final handler = app.handler;
      await tester.pumpWidget(app.app());
      await tester.pumpAndSettle();
      final mini = find.byKey(const ValueKey('mini-player-open'));
      handler.setPlaybackIssue(
        PlaybackIssue(PlaybackIssueKind.loadFailed, handler.songs.first),
      );
      await tester.pumpAndSettle();
      expect(find.text('歌曲加载失败').hitTestable(), findsOneWidget);
      expect(mini.hitTestable(), findsOneWidget);
      await tester.tap(mini);
      await tester.pumpAndSettle();
      final feedback = find.descendant(
        of: find.byType(PlayerScreen),
        matching: find.text('歌曲加载失败'),
      );
      expect(feedback.hitTestable(), findsOneWidget);
      final retry = find.byKey(const ValueKey('retry-playback-issue'));
      await tester.tap(retry.hitTestable());
      await tester.pumpAndSettle();
      expect(handler.issueRetries, 1);
      expect(feedback, findsNothing);
      expect(retry.hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an upstream denial is visible without offering blind retry', (
    tester,
  ) async {
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final handler = app.handler;
    await tester.pumpWidget(app.app());
    handler.setPlaybackIssue(
      PlaybackIssue(PlaybackIssueKind.denied, handler.songs.first),
    );
    await tester.pumpAndSettle();
    expect(find.text('当前账号无法播放完整歌曲').hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('retry-playback-issue')), findsNothing);
  });
}
