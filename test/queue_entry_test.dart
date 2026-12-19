import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';

import 'support/ui_app_harness.dart';

const current = Song(
  id: 'playing',
  title: '当前播放',
  hashes: AudioHashes(standard: 'current'),
);
const candidate = Song(
  id: 'candidate',
  title: '可添加的歌曲',
  hashes: AudioHashes(standard: 'candidate'),
);

void main() {
  testWidgets('search result overflow sends the exact song to play next', (
    tester,
  ) async {
    final harness = await UiAppHarness.create(songs: [current, candidate]);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(harness.app());
    harness.router.go('/search');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '歌曲');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final result = find.text(candidate.title).last;
    expect(result, findsOneWidget);
    final more = find.byTooltip('更多操作');
    expect(more, findsNWidgets(2));
    await tester.tap(more.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('播放下一首'));
    await tester.pumpAndSettle();

    expect(harness.handler.queueEdits, [
      (candidate, PlaybackQueuePlacement.next),
    ]);
    expect(harness.handler.mediaItem.value?.id, current.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inline queue adds a searched song without starting it', (
    tester,
  ) async {
    final harness = await UiAppHarness.create(songs: [current, candidate]);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(harness.app(textScale: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('播放队列'));
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    final add = find.descendant(
      of: find.byType(PlayerQueuePanel),
      matching: find.byTooltip('添加歌曲'),
    );
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('添加歌曲到队列'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, '可添加');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final result = find.text(candidate.title).last;
    await tester.ensureVisible(result);
    await tester.tap(result);
    await tester.pumpAndSettle();
    expect(harness.handler.queueEdits, [
      (candidate, PlaybackQueuePlacement.end),
    ]);
    expect(harness.handler.mediaItem.value?.id, current.id);
    expect(harness.handler.playCalls, 0);
    expect(find.text('添加歌曲到队列'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
