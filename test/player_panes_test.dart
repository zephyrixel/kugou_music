import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import 'support/player_ui_harness.dart';
import 'support/ui_app_harness.dart';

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

  testWidgets('the real wide player keeps art, one heading and live lyrics', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create(
      songs: const [
        Song(
          id: 'first',
          title: '山和海之间',
          hashes: AudioHashes(standard: '1'),
        ),
        Song(
          id: 'second',
          title: '沿途的风景',
          hashes: AudioHashes(standard: '2'),
        ),
      ],
    );
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(reduceMotion: false));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    final player = find.byType(PlayerScreen);
    expect(harness.router.routerDelegate.state.uri.path, '/player');
    Finder inside(Finder finder) =>
        find.descendant(of: player, matching: finder);
    Future<void> tapControl(String label) async {
      final button = inside(find.byTooltip(label));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tapControl('歌词');
    final artwork = inside(find.byType(Hero));
    final lyrics = inside(find.byType(LyricsPanel));
    expect(artwork, findsOneWidget);
    expect(tester.widget<Hero>(artwork).tag, 'player-artwork:first');
    expect(inside(find.text('山和海之间')), findsOneWidget);
    expect(lyrics, findsOneWidget);
    final cover = tester.getRect(artwork);
    final lyricsBounds = tester.getRect(lyrics);
    final play = tester.getCenter(inside(find.byTooltip('播放')));
    expect(cover.width, greaterThan(180));
    expect(cover.height, closeTo(cover.width, 0.01));
    expect(cover.right, lessThan(lyricsBounds.left));
    expect(play.dx, lessThan(lyricsBounds.left));

    await tester.tapAt(lyricsBounds.center);
    await tester.pumpAndSettle();
    expect(harness.handler.lastSeek, const Duration(seconds: 35));
    await tester.drag(lyrics, const Offset(0, -130));
    await tester.pumpAndSettle();
    expect(inside(find.text('回到当前歌词')), findsOneWidget);
    await tester.tap(inside(find.text('回到当前歌词')));
    await tester.pumpAndSettle();

    await tapControl('下一首');
    expect(harness.handler.nextCalls, 1);
    harness.handler.selectSong(1);
    await tester.pumpAndSettle();
    expect(tester.widget<Hero>(artwork).tag, 'player-artwork:second');
    expect(tester.widget<LyricsPanel>(lyrics).song.id, 'second');
    expect(inside(find.text('沿途的风景')), findsOneWidget);
    await tapControl('播放队列');
    expect(inside(find.byType(PlayerQueuePanel)), findsOneWidget);
    expect(lyrics, findsNothing);
    await tapControl('歌词');
    expect(lyrics, findsOneWidget);
    await tapControl('收起播放器');
    expect(player, findsNothing);
    expect(find.byKey(const ValueKey('mini-player-open')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'short landscape and large text keep readable lyrics and controls',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.binding.setSurfaceSize(const Size(900, 520));
      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mini-player-open')));
      await tester.pumpAndSettle();
      final player = find.byType(PlayerScreen);
      Finder inside(Finder finder) =>
          find.descendant(of: player, matching: finder);
      await tester.tap(inside(find.byTooltip('歌词')));
      await tester.pumpAndSettle();
      final cover = inside(find.byType(Hero));
      final lyrics = inside(find.byType(LyricsPanel));

      for (final (size, textScale, split) in [
        (const Size(900, 520), 1.0, true),
        (const Size(844, 390), 1.0, false),
        (const Size(900, 520), 2.0, false),
        (const Size(390, 844), 1.0, false),
        (const Size(900, 520), 1.0, true),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(harness.app(textScale: textScale));
        await tester.pumpAndSettle();
        expect(harness.router.routerDelegate.state.uri.path, '/player');
        expect(cover, split ? findsOneWidget : findsNothing);
        expect(lyrics, findsOneWidget);
        expect(tester.getSize(lyrics).height, greaterThan(180));
        final play = inside(find.byTooltip('播放'));
        await tester.ensureVisible(play);
        expect(play.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
