import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/app.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/features/player/player_control_deck.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_pane.dart';
import 'package:kgmusic/features/player/player_pane_viewport.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:kgmusic/features/player/player_visual.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'support/player_ui_harness.dart';
import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'real player panes keep one stationary control deck on rapid changes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(793, 360);
      tester.view.padding = const FakeViewPadding(
        left: 31,
        top: 38,
        bottom: 21,
      );
      tester.view.viewPadding = tester.view.padding;
      addTearDown(tester.view.reset);
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mini-player-open')));
      await tester.pumpAndSettle();

      final player = find.byType(PlayerScreen);
      Finder inside(Finder finder) =>
          find.descendant(of: player, matching: finder);
      Finder action(String name) => inside(find.byTooltip(name));
      final play = action('播放');
      final previous = action('上一首');
      final title = inside(find.byType(PlayerTrackHeading));
      final start = [tester.getRect(play), tester.getRect(previous)];
      final originalPlayer = tester.state(player);
      final originalTitle = tester.element(title);
      for (final name in ['歌词', '播放队列', '歌词', '歌词']) {
        await tester.tap(action(name));
        await tester.pump();
        for (final delay in [0, 16, 24]) {
          await tester.pump(Duration(milliseconds: delay));
          expect(tester.state(player), same(originalPlayer));
          expect(tester.element(title), same(originalTitle));
          expect([tester.getRect(play), tester.getRect(previous)], start);
        }
      }
      await tester.pumpAndSettle();
      expect(inside(find.byType(LyricsPanel)), findsNothing);
      expect(inside(find.byType(PlayerQueuePanel)), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'portrait keeps fading art in its original bounds and one title',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mini-player-open')));
      await tester.pumpAndSettle();
      final player = find.byType(PlayerScreen);
      final art = find.descendant(
        of: player,
        matching: find.byType(PlayerCoverFlight),
      );
      final title = find.descendant(
        of: player,
        matching: find.byType(PlayerTrackHeading),
      );
      final smallCover = find.descendant(
        of: title,
        matching: find.byKey(const ValueKey('player-heading-cover')),
      );
      final play = find.descendant(of: player, matching: find.byTooltip('播放'));
      expect(smallCover, findsNothing);
      final controlBounds = tester.getRect(play);
      final artBounds = tester.getRect(art);
      final titleElement = tester.element(title);
      final titleStart = tester.getTopLeft(title).dy;
      await tester.tap(find.byTooltip('播放队列'));
      await tester.pump();
      expect(tester.getRect(art), artBounds);
      expect(tester.getTopLeft(title).dy, titleStart);
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getRect(art), artBounds);
      expect(tester.element(title), same(titleElement));
      expect(tester.getTopLeft(title).dy, lessThan(titleStart));
      await tester.pumpAndSettle();
      expect(art, findsNothing);
      expect(smallCover, findsOneWidget);
      expect(tester.getSize(smallCover), const Size(64, 64));
      expect(tester.getRect(play), controlBounds);
      expect(tester.element(title), same(titleElement));
      await tester.tap(find.byTooltip('播放队列'));
      await tester.pumpAndSettle();
      expect(art, findsOneWidget);
      expect(smallCover, findsNothing);
      expect(tester.getRect(play), controlBounds);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a visible outgoing pane cannot receive focus or presses', (
    tester,
  ) async {
    final pane = ValueNotifier(PlayerPane.artwork);
    final artFocus = FocusNode();
    final lyricFocus = FocusNode();
    addTearDown(pane.dispose);
    addTearDown(artFocus.dispose);
    addTearDown(lyricFocus.dispose);
    final events = <PlayerPane>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 220,
            height: 150,
            child: ValueListenableBuilder(
              valueListenable: pane,
              builder: (context, active, _) => PlayerPaneViewport(
                pane: active,
                builder: (context, candidate) => Align(
                  alignment: candidate == PlayerPane.artwork
                      ? Alignment.topLeft
                      : Alignment.topRight,
                  child: TextButton(
                    focusNode: candidate == PlayerPane.artwork
                        ? artFocus
                        : lyricFocus,
                    onPressed: () => events.add(candidate),
                    child: Text(candidate.name),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    artFocus.requestFocus();
    await tester.pump();
    expect(artFocus.hasFocus, isTrue);
    pane.value = PlayerPane.lyrics;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(find.text('artwork'), findsOneWidget);
    expect(artFocus.hasFocus, isFalse);
    await tester.tapAt(tester.getCenter(find.text('artwork')));
    expect(events, isEmpty);

    lyricFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(events, [PlayerPane.lyrics]);

    pane.value = PlayerPane.artwork;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(lyricFocus.hasFocus, isFalse);
    await tester.tapAt(tester.getCenter(find.text('lyrics')));
    expect(events, [PlayerPane.lyrics]);
    await tester.tap(find.text('artwork').hitTestable());
    expect(events, [PlayerPane.lyrics, PlayerPane.artwork]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('real Android controls take a vertical drag only with overflow', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 792);
    addTearDown(tester.view.reset);
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    final errors = AppErrorBus();
    addTearDown(errors.dispose);
    await tester.pumpWidget(
      harness.app(
        rootWidget: ProviderScope(
          overrides: [appErrorBusProvider.overrideWithValue(errors)],
          child: const KgMusicApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();

    final deck = find.byType(PlayerControlDeck);
    final scroll = find.descendant(of: deck, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scroll).position;
    expect(position.maxScrollExtent, 0);
    final bounds = tester.getRect(scroll);
    for (final sign in [1, -1]) {
      final gesture = await tester.startGesture(
        Offset(bounds.left + 5, bounds.center.dy),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, sign * 6.0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(position.pixels, 0);
      await gesture.up();
      await tester.pumpAndSettle();
    }

    tester.view.physicalSize = const Size(320, 340);
    await tester.pumpAndSettle();
    final outer = find
        .ancestor(of: deck, matching: find.byType(Scrollable))
        .first;
    expect(
      tester.state<ScrollableState>(outer).position.maxScrollExtent,
      greaterThan(0),
    );
    await tester.ensureVisible(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('播放队列').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
    expect(find.byType(PlayerCoverFlight), findsOneWidget);
    expect(find.byKey(const ValueKey('player-cover:demo')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('immersive-artwork-fade')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('歌词'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerCoverFlight), findsNothing);
    expect(find.byType(LyricsPanel), findsOneWidget);
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    expect(find.byType(LyricsPanel), findsNothing);
    expect(find.byType(PlayerQueuePanel), findsOneWidget);
    expect(find.byType(PlayerScreen), findsOneWidget);
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerCoverFlight), findsOneWidget);
    expect(find.byType(PlayerQueuePanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('queue keeps compact rows, swipe actions and the playback deck', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final handler = _EditableQueue();
    addTearDown(handler.close);
    await tester.pumpWidget(
      playerUiApp(
        handler: handler,
        home: const PlayerScreen(),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle();
    final play = find.byTooltip('播放');
    final transport = tester.getRect(play);
    await tester.tap(find.byTooltip('播放队列'));
    await tester.pumpAndSettle();

    Finder inQueue(Finder finder) =>
        find.descendant(of: find.byType(PlayerQueuePanel), matching: finder);
    final first = inQueue(find.text('下一首'));
    final second = inQueue(find.text('再下一首'));
    expect(tester.getRect(play), transport);
    expect(first.hitTestable(), findsOneWidget);
    expect(second.hitTestable(), findsOneWidget);
    expect(inQueue(find.text('歌手乙')), findsOneWidget);
    expect(inQueue(find.textContaining('专辑乙')), findsNothing);
    expect(inQueue(find.byTooltip('待播歌曲操作')), findsNothing);
    expect(inQueue(find.byTooltip('拖动排序')), findsNWidgets(2));
    expect(
      tester.getTopLeft(second).dy - tester.getTopLeft(first).dy,
      lessThan(64),
    );
    expect(inQueue(find.text('添加歌曲')).hitTestable(), findsOneWidget);

    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(handler.jumpedTo, [1]);

    await tester.longPress(second);
    await tester.pumpAndSettle();
    expect(find.text('向上移').hitTestable(), findsOneWidget);
    expect(find.text('从队列移除').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('向上移'), findsNothing);

    await tester.drag(first, const Offset(-280, 0));
    await tester.pumpAndSettle();
    // Opening the drawer must not remove the song until the button is tapped.
    expect(handler.removed, isEmpty);
    final remove = inQueue(find.byIcon(CupertinoIcons.minus_circle_fill));
    expect(remove.hitTestable(), findsOneWidget);
    await tester.tap(remove.hitTestable());
    await tester.pumpAndSettle();
    expect(handler.removed, [1]);
    expect(tester.getRect(play), transport);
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
    final artwork = inside(find.byType(PlayerCoverFlight));
    final lyrics = inside(find.byType(LyricsPanel));
    expect(artwork, findsOneWidget);
    expect(
      inside(find.byKey(const ValueKey('player-cover:first'))),
      findsOneWidget,
    );
    expect(inside(find.text('山和海之间')), findsOneWidget);
    expect(lyrics, findsOneWidget);
    final cover = tester.getRect(artwork);
    final lyricsBounds = tester.getRect(lyrics);
    final play = tester.getCenter(inside(find.byTooltip('播放')));
    expect(cover.width, greaterThan(180));
    expect(cover.height, closeTo(cover.width, 0.01));
    expect(cover.right, lessThan(lyricsBounds.left));
    expect(play.dx, lessThan(lyricsBounds.left));
    expect(
      tester.getTopLeft(inside(find.text('山和海之间'))).dx,
      greaterThan(cover.right),
    );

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
    expect(
      inside(find.byKey(const ValueKey('player-cover:second'))),
      findsOneWidget,
    );
    expect(tester.widget<LyricsPanel>(lyrics).song.id, 'second');
    expect(inside(find.text('沿途的风景')), findsOneWidget);
    await tapControl('播放队列');
    expect(inside(find.byType(PlayerQueuePanel)), findsOneWidget);
    expect(lyrics, findsNothing);
    await tapControl('歌词');
    expect(lyrics, findsOneWidget);
    final toggle = inside(find.byTooltip('歌词'));
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(lyrics, findsOneWidget);
    await tapControl('收起播放器');
    expect(player, findsNothing);
    expect(find.byKey(const ValueKey('mini-player-open')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape lyrics keep full pane action targets', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    expect(harness.router.routerDelegate.state.uri.path, '/player');

    final player = find.byType(PlayerScreen);
    Finder inside(Finder finder) =>
        find.descendant(of: player, matching: finder);
    Finder control(String tooltip) => inside(find.byTooltip(tooltip));
    final lyrics = inside(find.byType(LyricsPanel));
    final heading = inside(find.byType(PlayerTrackHeading));
    final grabber = inside(find.byKey(const ValueKey('player-grabber')));
    final queue = inside(find.byType(PlayerQueuePanel));
    final lyricsButton = control('歌词');
    final qualityButton = control('切换播放音质');
    final queueButton = control('播放队列');
    final playButton = control('播放');
    await tester.tap(lyricsButton);
    await tester.pumpAndSettle();
    expect(lyrics, findsOneWidget);

    final screenshotInsets = const FakeViewPadding(
      left: 31,
      top: 38,
      bottom: 21,
    );
    for (final (size, inset, scale, direction) in [
      (const Size(793, 360), screenshotInsets, 1.0, TextDirection.ltr),
      (
        const Size(793, 360),
        const FakeViewPadding(left: 31, bottom: 21),
        1.0,
        TextDirection.ltr,
      ),
      (const Size(793, 360), screenshotInsets, 2.0, TextDirection.ltr),
      (const Size(780, 320), screenshotInsets, 2.0, TextDirection.ltr),
      (const Size(793, 250), screenshotInsets, 2.0, TextDirection.ltr),
      (
        const Size(793, 360),
        const FakeViewPadding(right: 31, top: 38, bottom: 21),
        1.0,
        TextDirection.rtl,
      ),
      (const Size(1280, 780), FakeViewPadding.zero, 1.0, TextDirection.ltr),
    ]) {
      tester.view.physicalSize = size;
      tester.view.padding = inset;
      tester.view.viewPadding = inset;
      await tester.pumpWidget(
        harness.app(
          textScale: scale,
          builder: (_, child) =>
              Directionality(textDirection: direction, child: child),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<PlayerTrackHeading>(heading).leading, isNull);
      expect(
        tester.getTopLeft(heading).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(grabber).dy),
        reason: 'Content stays below the close target at $size.',
      );
      expect(grabber.hitTestable(), findsOneWidget);
      expect(
        playButton.hitTestable(),
        findsOneWidget,
        reason: 'Transport stays visible at $size with $scale text.',
      );
      final playCenter = tester.getCenter(playButton);
      final lyricsCenter = tester.getCenter(lyrics);
      if (direction == TextDirection.rtl) {
        expect(playCenter.dx, greaterThan(lyricsCenter.dx));
      } else {
        expect(playCenter.dx, lessThan(lyricsCenter.dx));
      }
      for (final button in [lyricsButton, qualityButton, queueButton]) {
        final bounds = tester.getRect(button);
        expect(bounds.height, greaterThanOrEqualTo(48));
        expect(bounds.bottom, lessThanOrEqualTo(size.height - inset.bottom));
        for (final dy in [-0.95, 0.0, 0.95]) {
          expect(button.hitTestable(at: Alignment(0, dy)), findsOneWidget);
        }
      }
      expect(lyrics, findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(qualityButton);
    await tester.pumpAndSettle();
    final qualityItems = find.byType(GlassMenuItem);
    expect(qualityItems, findsWidgets);
    // The immersive player stays dark even in a light app. Verify the
    // package's rendered labels, not the adapter's unevaluated colors.
    final firstTitle = tester.widget<GlassMenuItem>(qualityItems.first).title;
    final rendered = tester.widget<Text>(
      find.descendant(of: qualityItems.first, matching: find.text(firstTitle)),
    );
    expect(rendered.style!.color!.computeLuminance(), greaterThan(0.55));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(qualityItems, findsNothing);
    await tester.tap(queueButton);
    await tester.pumpAndSettle();
    expect(queue, findsOneWidget);
    await tester.ensureVisible(lyricsButton);
    await tester.tap(lyricsButton);
    await tester.pumpAndSettle();
    expect(lyrics, findsOneWidget);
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
      final cover = inside(find.byType(PlayerCoverFlight));
      final lyrics = inside(find.byType(LyricsPanel));

      final lyricsState = tester.state(lyrics);
      await tester.drag(lyrics, const Offset(0, -100));
      await tester.pumpAndSettle();
      final follow = inside(find.text('回到当前歌词'));
      expect(follow, findsOneWidget);

      FocusNode? focusedPlay() {
        final node = FocusManager.instance.primaryFocus;
        final tip = node?.context?.findAncestorWidgetOfExactType<Tooltip>();
        return tip?.message == '播放' ? node : null;
      }

      for (var i = 0; i < 25 && focusedPlay() == null; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      final playFocus = focusedPlay();
      expect(playFocus, isNotNull);

      for (final (size, textScale, split) in [
        (const Size(900, 520), 1.0, true),
        (const Size(844, 390), 1.0, true),
        (const Size(620, 340), 1.0, true),
        (const Size(560, 320), 1.0, false),
        (const Size(900, 520), 2.0, true),
        (const Size(390, 844), 1.0, false),
        (const Size(900, 520), 1.0, true),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(harness.app(textScale: textScale));
        await tester.pumpAndSettle();
        expect(harness.router.routerDelegate.state.uri.path, '/player');
        expect(cover, split ? findsOneWidget : findsNothing);
        expect(lyrics, findsOneWidget);
        expect(tester.state(lyrics), same(lyricsState));
        expect(follow, findsOneWidget);
        expect(tester.getSize(lyrics).height, greaterThan(180));
        if (split) {
          final coverBounds = tester.getRect(cover);
          expect(coverBounds.right, lessThan(tester.getTopLeft(lyrics).dx));
          expect(
            coverBounds.width,
            greaterThanOrEqualTo(size.height >= 390 ? 90 : 56),
          );
        }
        final play = inside(find.byTooltip('播放'));
        await tester.ensureVisible(play);
        expect(play.hitTestable(), findsOneWidget);
        expect(focusedPlay(), same(playFocus));
        expect(tester.takeException(), isNull);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(harness.handler.playCalls, 1);
    },
  );
}

class _EditableQueue extends PlayerUiHandler {
  _EditableQueue()
    : super(
        songs: const [
          Song(
            id: 'playing',
            title: '当前歌曲',
            hashes: AudioHashes(standard: '1'),
          ),
          Song(
            id: 'next',
            title: '下一首',
            artist: '歌手乙',
            album: '专辑乙',
            hashes: AudioHashes(standard: '2'),
          ),
          Song(
            id: 'last',
            title: '再下一首',
            hashes: AudioHashes(standard: '3'),
          ),
        ],
      );

  final jumpedTo = <int>[];
  final removed = <int>[];

  @override
  Future<void> skipToQueueItem(int index) async => jumpedTo.add(index);

  @override
  Future<void> removeQueueItemAt(int index) async => removed.add(index);
}
