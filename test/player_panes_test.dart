import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/player_ui_harness.dart';

void main() {
  testWidgets('cover, lyrics and queue share a single live player route', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final handler = PlayerUiHandler();
    addTearDown(handler.close);
    await tester.pumpWidget(
      playerUiApp(
        handler: handler,
        home: const PlayerScreen(),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsOneWidget);
    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'player-artwork:demo');
    expect(
      find.byKey(const ValueKey('immersive-artwork-fade')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('歌词'));
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsNothing);
    expect(find.byType(LyricsPanel), findsOneWidget);
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    expect(find.byType(LyricsPanel), findsNothing);
    expect(find.byType(PlayerQueuePanel), findsOneWidget);
    expect(find.byType(PlayerScreen), findsOneWidget);
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsOneWidget);
    expect(find.byType(PlayerQueuePanel), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
