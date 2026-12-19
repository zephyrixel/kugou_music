import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/app.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/features/player/player_issue_notice.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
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

  testWidgets('failed next song uses a single toast and a durable menu retry', (
    tester,
  ) async {
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    final bus = AppErrorBus();
    addTearDown(bus.dispose);
    const failed = Song(
      id: 'failed',
      title: '下一首',
      hashes: AudioHashes(standard: 'failed'),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 792);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      app.app(
        rootWidget: ProviderScope(
          overrides: [appErrorBusProvider.overrideWithValue(bus)],
          child: const KgMusicApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final mini = find.byKey(const ValueKey('mini-player-open'));
    final initialMini = tester.getRect(mini);
    final issue = PlaybackIssue(PlaybackIssueKind.loadFailed, failed);
    app.handler.setPlaybackIssue(issue);
    await tester.pumpAndSettle();
    expect(tester.getRect(mini), initialMini);
    final toast = find.byType(GlassToast);
    expect(toast, findsOneWidget);
    expect(find.text('下一首：歌曲加载失败'), findsOneWidget);

    await tester.tap(mini);
    await tester.pumpAndSettle();
    final player = find.byType(PlayerScreen);
    final play = find.descendant(of: player, matching: find.byTooltip('播放'));
    final queue = find.descendant(of: player, matching: find.byTooltip('播放队列'));
    final layout = [tester.getRect(play), tester.getRect(queue)];
    expect(toast, findsOneWidget);
    expect(find.byType(PlayerIssueNotice), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(toast, findsNothing);
    expect([tester.getRect(play), tester.getRect(queue)], layout);

    await tester.tap(find.byTooltip('更多播放操作'));
    await tester.pumpAndSettle();
    final retry = find.text('重试《下一首》');
    expect(retry, findsOneWidget);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(app.handler.issueRetries, 1);
    expect(app.handler.playbackIssue, isNull);
    expect([tester.getRect(play), tester.getRect(queue)], layout);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'new denial replaces old retry without changing current playback',
    (tester) async {
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      final bus = AppErrorBus();
      addTearDown(bus.dispose);
      await tester.pumpWidget(
        app.app(
          rootWidget: ProviderScope(
            overrides: [appErrorBusProvider.overrideWithValue(bus)],
            child: const KgMusicApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final song = app.handler.songs.first;
      app.handler.setPlaybackIssue(
        PlaybackIssue(PlaybackIssueKind.loadFailed, song),
      );
      await tester.pumpAndSettle();
      expect(find.text('重试'), findsOneWidget);
      app.handler.setPlaybackIssue(
        PlaybackIssue(PlaybackIssueKind.denied, song),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GlassToast), findsOneWidget);
      expect(find.text('${song.title}：当前账号无法播放完整歌曲'), findsOneWidget);
      expect(find.text('重试'), findsNothing);
      expect(app.handler.mediaItem.value?.id, song.id);
      expect(app.handler.issueRetries, 0);
    },
  );
}
