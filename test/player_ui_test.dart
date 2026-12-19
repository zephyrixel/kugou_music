import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/app/playback_shell.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/artwork_backdrop.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:kgmusic/features/player/player_backdrop.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_ambience_cache.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/playback_progress_bar.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/app/music_destination.dart';

import 'support/player_ui_harness.dart';
import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'real player separates short tap from held seek and stops on cancel or track switch',
    (tester) async {
      final harness = await UiAppHarness.create(
        songs: const [
          Song(
            id: 'a',
            title: '第一首',
            hashes: AudioHashes(standard: 'a'),
          ),
          Song(
            id: 'b',
            title: '第二首',
            hashes: AudioHashes(standard: 'b'),
          ),
        ],
      );
      addTearDown(harness.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(harness.app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mini-player-open')));
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
      final next = find.byTooltip('下一首');
      final previous = find.byTooltip('上一首');
      await tester.tap(next);
      expect(harness.handler.nextCalls, 1);
      await tester.longPress(next);
      await tester.pump(const Duration(milliseconds: 650));
      expect(harness.handler.heldSeekSteps, isEmpty);

      harness.handler.holdSeekable = true;
      final forward = await tester.startGesture(tester.getCenter(next));
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 310));
      expect(harness.handler.heldSeekSteps, [
        const Duration(seconds: 5),
        const Duration(seconds: 5),
      ]);
      await forward.up();
      await tester.pump(const Duration(milliseconds: 900));
      expect(harness.handler.nextCalls, 1);
      expect(harness.handler.heldSeekSteps, hasLength(2));

      final backward = await tester.startGesture(tester.getCenter(previous));
      await tester.pump(const Duration(milliseconds: 550));
      expect(harness.handler.heldSeekSteps.last, const Duration(seconds: -5));
      await backward.cancel();
      await tester.pump(const Duration(milliseconds: 900));
      expect(harness.handler.heldSeekSteps, hasLength(3));
      expect(harness.handler.previousCalls, 0);

      final switching = await tester.startGesture(tester.getCenter(next));
      await tester.pump(const Duration(milliseconds: 550));
      expect(harness.handler.heldSeekSteps, hasLength(4));
      harness.handler.selectSong(1);
      await tester.pump(const Duration(milliseconds: 900));
      await switching.up();
      expect(harness.handler.heldSeekSteps, hasLength(4));
      expect(harness.handler.nextCalls, 1);

      final nextButton = find.descendant(of: next, matching: find.byType(Icon));
      final focus = Focus.of(tester.element(nextButton));
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(harness.handler.heldSeekSteps.last, const Duration(seconds: 5));
      expect(harness.handler.heldSeekSteps, hasLength(5));

      final leaving = await tester.startGesture(tester.getCenter(next));
      await tester.pump(const Duration(milliseconds: 550));
      expect(harness.handler.heldSeekSteps, hasLength(6));
      final navigator = Navigator.of(tester.element(next));
      final covering = navigator.push<void>(
        MaterialPageRoute(builder: (_) => const Scaffold(body: Text('覆盖播放器'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await leaving.up();
      expect(harness.handler.heldSeekSteps, hasLength(6));
      expect(find.text('覆盖播放器'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      await covering;
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('home opens and closes with warm, full-resolution ambience', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1170, 2532);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final dir = Directory.systemTemp.createTempSync('kg-player-art');
    addTearDown(() => dir.deleteSync(recursive: true));
    final cover = File.fromUri(dir.uri.resolve('cover.png'));
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xFF761BC2), BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(2048, 2048);
      try {
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await cover.writeAsBytes(png.buffer.asUint8List());
      } finally {
        image.dispose();
        picture.dispose();
      }
    });

    final app = await UiAppHarness.create(
      songs: [
        Song(
          id: 'large-art',
          title: '高分辨率封面',
          artworkUrl: cover.uri.toString(),
          hashes: const AudioHashes(standard: 'large-art'),
        ),
      ],
    );
    addTearDown(app.dispose);
    final open = find.byKey(const ValueKey('mini-player-open'));
    final item = app.handler.mediaItem.value;
    final screen = GlobalKey();
    late final ImageProvider<Object> source;
    late final PlayerAmbienceCache ambience;
    late final PlayerAmbienceKey ambienceKey;
    late final ImageConfiguration configuration;
    final warmed = await tester.runAsync(() async {
      await tester.pumpWidget(
        app.app(
          reduceMotion: false,
          theme: buildKgTheme(brightness: Brightness.dark),
          builder: (_, child) => RepaintBoundary(key: screen, child: child),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(open);
      source = playerArtworkSource(context, item)!;
      configuration = createLocalImageConfiguration(context);
      ambience = ProviderScope.containerOf(
        context,
      ).read(playerAmbienceCacheProvider);
      ambienceKey = (
        source: source,
        size: MediaQuery.sizeOf(context),
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        base: KgColors.dark.elevatedHigh,
      );
      final key = await source.obtainKey(configuration);
      // Let the actual dock prewarm both outputs. Do not resolve the provider
      // from the test, which would hide a missing production prewarm.
      final cache = PaintingBinding.instance.imageCache;
      for (var i = 0; i < 300 && !ambience.contains(ambienceKey); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        // Drive the frames requested by the home cover's first-frame reveal.
        await tester.pump(const Duration(milliseconds: 16));
      }
      return cache.statusForKey(key).keepAlive &&
          ambience.contains(ambienceKey);
    });
    expect(warmed, isTrue);
    expect((source as ResizeImage).width, 1080);

    final fade = find.byKey(const ValueKey('immersive-artwork-fade'));
    final art = find.descendant(of: fade, matching: find.byType(Image));
    final pixels = find.descendant(of: art, matching: find.byType(RawImage));
    Image assertArt() {
      expect(art, findsOneWidget);
      expect(tester.widget<RawImage>(pixels).image!.width, 1080);
      final widget = tester.widget<Image>(art);
      expect(widget.image, source);
      return widget;
    }

    final player = find.byType(PlayerScreen);
    final background = find.byKey(const ValueKey('player-ambience-cache'));
    final liveBackground = find.descendant(
      of: player,
      matching: find.byType(ArtworkBackdrop),
    );
    ui.Image assertCachedBackdrop() {
      expect(liveBackground, findsNothing);
      final image = tester.widget<RawImage>(background).image!;
      expect((image.width, image.height), (1170, 2532));
      return image;
    }

    final title = find.descendant(of: player, matching: find.text('高分辨率封面'));
    Future<bool> checkPaintedTitle() async {
      // The dark scrim and blur cannot reach this blue threshold for the
      // fixture; only actual cover pixels can accompany the title's white ink.
      final bounds = tester.getRect(title).deflate(1);
      final screenBox = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(screen),
      );
      final counts = await tester.runAsync(() async {
        final frame = await screenBox.toImage();
        try {
          final pixels = (await frame.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          var ink = 0;
          var album = 0;
          for (var y = bounds.top.ceil(); y < bounds.bottom.floor(); y++) {
            for (var x = bounds.left.ceil(); x < bounds.right.floor(); x++) {
              final i = (y * frame.width + x) * 4;
              final r = pixels.getUint8(i);
              final g = pixels.getUint8(i + 1);
              final b = pixels.getUint8(i + 2);
              if (r > 175 && g > 175 && b > 175) ink++;
              if (b > 120 && b - g > 40 && r - g > 20) album++;
            }
          }
          return (ink: ink, album: album);
        } finally {
          frame.dispose();
        }
      });
      if (counts!.album < 4) return false;
      expect(
        counts.ink,
        greaterThan(10),
        reason: 'heading paints over the cover',
      );
      return true;
    }

    Future<void> checkFlightWindow(Animation<double> progress) async {
      var overlap = false;
      for (var i = 0; i < 7; i++) {
        final t = progress.value;
        if (t > .9 && t < .99) {
          overlap = await checkPaintedTitle() || overlap;
        }
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(overlap, isTrue, reason: 'a moving cover reaches the title');
    }

    await tester.tap(open);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 42));
    final opened = assertArt();
    final backdrop = assertCachedBackdrop();
    await tester.pump(const Duration(milliseconds: 50));
    expect(assertArt(), same(opened));
    expect(assertCachedBackdrop(), same(backdrop));
    final route = ModalRoute.of(tester.element(player))!;
    for (var i = 0; i < 40 && route.animation!.value < .92; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    await checkFlightWindow(route.animation!);
    await tester.pumpAndSettle();
    assertArt();
    await tester.tap(find.byTooltip('收起播放器'));
    await tester.pump();
    await checkFlightWindow(route.animation!);
    expect(assertCachedBackdrop(), same(backdrop));
    final closing = assertArt();
    await tester.pump(const Duration(milliseconds: 50));
    expect(assertArt(), same(closing));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerScreen), findsNothing);
    expect(open.hitTestable(), findsOneWidget);

    ambience.didHaveMemoryPressure();
    expect(ambience.contains(ambienceKey), isFalse);
    await tester.tap(open);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 42));
    expect(liveBackground, findsOneWidget);
    expect(background, findsNothing);
    await tester.runAsync(() async {
      // Simulate a prewarm that only completes after the route already
      // selected its original renderer.
      ambience.retain(ambienceKey);
      ambience.warm(ambienceKey, configuration, canStart: () => true);
      for (var i = 0; i < 300 && !ambience.contains(ambienceKey); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(ambience.contains(ambienceKey), isTrue);
    await tester.pump(const Duration(milliseconds: 50));
    expect(liveBackground, findsOneWidget);
    expect(background, findsNothing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'player closing during a dock layout change lands on the live mini player',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      const padding = FakeViewPadding(left: 24, right: 12, bottom: 34);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      await tester.pumpWidget(app.app(reduceMotion: false));
      await tester.pumpAndSettle();
      final mini = find.byKey(
        const ValueKey('mini-player-open'),
        skipOffstage: false,
      );
      final dock = find.bySemanticsIdentifier('kg-dock-home');
      final clip = find.byKey(const ValueKey('player-dock-return'));
      final full = tester.getRect(mini);
      expect(full.left, closeTo(24, 0.1));
      expect(tester.getCenter(dock).dx, greaterThan(full.left));
      final scroll = await tester.startGesture(const Offset(193, 360));
      for (var i = 0; i < 16; i++) {
        await scroll.moveBy(const Offset(0, -14));
        await tester.pump(const Duration(milliseconds: 4));
        final x = tester.getRect(mini).left;
        if (x > full.left + 12 && x < full.left + 60) break;
      }
      final mid = tester.getRect(mini);
      expect(mid.left, inExclusiveRange(full.left + 12, full.left + 60));
      await tester.tap(mini);
      await scroll.up();
      await tester.pumpAndSettle();
      final target = tester.getRect(mini);
      expect(target.left - mid.left, greaterThan(10));
      await tester.tap(find.byTooltip('收起播放器'));
      await tester.pump();
      Rect? last;
      for (var tick = 0; tick < 120 && clip.evaluate().isNotEmpty; tick++) {
        final clipper = tester.widget<ClipRRect>(clip).clipper!;
        last = clipper.getClip(tester.getSize(clip)).outerRect;
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(clip, findsNothing);
      expect(last!.left, closeTo(target.left, 1));
      expect(last.top, closeTo(target.top, 1));
      expect(last.width, closeTo(target.width, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ambient motion resumes after a route returns and stops offscreen', (
    tester,
  ) async {
    final handler = PlayerUiHandler();
    addTearDown(handler.close);
    // A backdrop only animates when there is an actual decoded image.
    final artwork = MemoryImage(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPQj58IAAHgASDZwzleAAAAAElFTkSuQmCC',
      ),
    );
    await tester.pumpWidget(
      playerUiApp(
        handler: handler,
        home: Scaffold(
          body: PlayerArtworkReady(
            source: artwork,
            builder: (_, frames) => PlayerBackdrop(
              handler: handler,
              frames: frames,
              base: Colors.black,
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(artwork, tester.element(find.byType(PlayerBackdrop))),
    );
    await tester.pumpAndSettle();
    await handler.play();
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    final navigator = Navigator.of(tester.element(find.byType(PlayerBackdrop)));
    final coveringRoute = MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Text('覆盖页面')),
    );
    navigator.push<void>(coveringRoute);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    navigator.pop();
    await tester.pump();
    // Let the route finish without waiting for the intentionally looping motion.
    await tester.pump(coveringRoute.reverseTransitionDuration);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    await handler.pause();
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the dock can appear with reduced motion and yield space to the keyboard',
    (tester) async {
      final handler = PlayerUiHandler();
      addTearDown(handler.close);
      addTearDown(tester.view.resetViewInsets);
      final item = handler.mediaItem.value;
      handler.mediaItem.add(null);
      final router = GoRouter(
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => PlaybackShell(
              location: state.uri.path,
              child: AppShell(navigationShell: shell),
            ),
            branches: [
              for (final destination in MusicDestination.values)
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: destination.path,
                      builder: (_, _) => const Scaffold(body: Text('内容')),
                    ),
                  ],
                ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        playerUiScope(
          handler: handler,
          child: MaterialApp.router(
            theme: buildKgTheme(),
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      handler.mediaItem.add(item);
      await tester.pumpAndSettle();
      expect(find.byTooltip('下一首'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byTooltip('下一首'), findsNothing);
      expect(handler.mediaItem.value, item);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byTooltip('下一首'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'player controls remain usable on small, wide, and large-text screens',
    (tester) async {
      final handler = PlayerUiHandler(
        songs: const [
          Song(
            id: 'long',
            title: '一首很长的歌曲标题 A long song title',
            artist: '歌手名称与其他参与演出的音乐人',
            hashes: AudioHashes(standard: 'hash'),
          ),
        ],
      );
      addTearDown(handler.close);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final configuration in [
        (const Size(280, 640), 1.0),
        (const Size(320, 568), 1.0),
        (const Size(390, 844), 2.0),
        (const Size(844, 390), 1.0),
        (const Size(1280, 800), 1.0),
      ]) {
        await tester.binding.setSurfaceSize(configuration.$1);
        await tester.pumpWidget(
          playerUiApp(
            handler: handler,
            home: const PlayerScreen(),
            reduceMotion: true,
            textScale: configuration.$2,
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip('播放'));
        final previousCalls = handler.playCalls;
        await tester.tap(find.byTooltip('播放'));
        await tester.pump();
        expect(handler.playCalls, previousCalls + 1);
        await handler.pause();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'a cancelled player drag preserves the route and a full drag dismisses it',
    (tester) async {
      final handler = PlayerUiHandler();
      addTearDown(handler.close);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(playerUiApp(handler: handler, home: _Launcher()));
      await tester.tap(find.text('打开播放器'));
      await tester.pumpAndSettle();

      final region = find.byKey(const ValueKey('player-grabber'));
      final gesture = await tester.startGesture(tester.getCenter(region));
      await gesture.moveBy(const Offset(0, 70));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
      expect(
        Navigator.of(
          tester.element(find.byType(PlayerScreen)),
        ).userGestureInProgress,
        isFalse,
      );

      await tester.drag(region, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsNothing);
      expect(find.text('打开播放器'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('releasing an old progress drag does not seek the next song', (
    tester,
  ) async {
    final handler = PlayerUiHandler(
      songs: const [
        Song(
          id: 'a',
          title: 'First',
          hashes: AudioHashes(standard: 'a'),
        ),
        Song(
          id: 'b',
          title: 'Second',
          hashes: AudioHashes(standard: 'b'),
        ),
      ],
    );
    addTearDown(handler.close);
    await tester.pumpWidget(
      playerUiApp(
        handler: handler,
        home: const PlayerScreen(),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle();
    final slider = find.descendant(
      of: find.byType(PlaybackProgressBar),
      matching: find.byType(glass.GlassSlider),
    );
    final drag = await tester.startGesture(tester.getCenter(slider));
    await drag.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(handler.lastSeek, isNull);

    handler.selectSong(1);
    await tester.pumpAndSettle();
    await drag.up();
    await tester.pump();

    expect(handler.mediaItem.value?.id, 'b');
    expect(handler.lastSeek, isNull);
    await tester.drag(slider, const Offset(70, 0));
    await tester.pump();
    expect(handler.lastSeek, isNotNull);
  });

  testWidgets('buffering permits pausing and next track commands', (
    tester,
  ) async {
    final handler = PlayerUiHandler();
    addTearDown(handler.close);
    handler.playbackState.add(
      PlaybackState(
        playing: true,
        processingState: AudioProcessingState.buffering,
      ),
    );
    await tester.pumpWidget(
      playerUiApp(
        handler: handler,
        home: const PlayerScreen(),
        reduceMotion: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('暂停'));
    await tester.pump();
    await tester.tap(find.byTooltip('下一首'));
    await tester.pump();

    expect(handler.pauseCalls, 1);
    expect(handler.nextCalls, 1);
  });

  testWidgets('lyrics and seeking remain usable with reduced motion', (
    tester,
  ) async {
    final handler = PlayerUiHandler();
    addTearDown(handler.close);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      playerUiApp(handler: handler, home: _Launcher(), reduceMotion: true),
    );
    await tester.tap(find.text('打开播放器'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('歌词'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(LyricsPanel),
        matching: find.byType(ListView),
      ),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.descendant(
        of: find.byType(PlaybackProgressBar),
        matching: find.byType(glass.GlassSlider),
      ),
      const Offset(60, 0),
    );
    await tester.pumpAndSettle();
    expect(handler.lastSeek, isNotNull);
    expect(find.byType(PlayerScreen), findsOneWidget);
    await tester.tap(find.byTooltip('收起播放器'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Launcher extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Expanded(
          child: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                const PlayerTransitionPage<void>(
                  child: PlayerScreen(),
                ).createRoute(context),
              ),
              child: const Text('打开播放器'),
            ),
          ),
        ),
        const MiniPlayer(),
      ],
    ),
  );
}
