import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/features/playlists/playlist_scaffold.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

void main() {
  for (final scenario in [
    (
      size: const Size(320, 720),
      brightness: Brightness.light,
      solid: false,
      reduceMotion: false,
      textScale: 1.0,
      top: 24.0,
      public: false,
    ),
    (
      size: const Size(668, 320),
      brightness: Brightness.dark,
      solid: true,
      reduceMotion: true,
      textScale: 2.0,
      top: 0.0,
      public: true,
    ),
  ]) {
    testWidgets('playlist chrome has one paint boundary at ${scenario.size}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = scenario.size;
      tester.view.viewPadding = FakeViewPadding(top: scenario.top);
      tester.view.padding = tester.view.viewPadding;
      addTearDown(tester.view.reset);
      final songs = [
        for (var id = 0; id < 30; id++)
          Song(
            id: 'test:$id',
            title: 'Fixture track $id',
            artist: 'Artist',
            hashes: const AudioHashes(standard: 'test'),
          ),
      ];
      const playlist = Playlist(
        name: '示例收藏歌单',
        localId: 'remote:4',
        listId: 4,
        count: 30,
        isPrivate: true,
        isMyFavorite: false,
        isDefaultCollect: false,
      );
      final app = await UiAppHarness.create(
        songs: songs,
        playlists: [playlist],
      );
      addTearDown(app.dispose);
      await app.settings.setReduceTransparency(scenario.solid);
      final frame = GlobalKey();
      await tester.pumpWidget(
        app.app(
          theme: buildKgTheme(brightness: scenario.brightness),
          textScale: scenario.textScale,
          reduceMotion: scenario.reduceMotion,
          builder: (_, child) => RepaintBoundary(key: frame, child: child),
        ),
      );
      unawaited(
        app.router.push(
          '/playlist',
          extra: scenario.public
              ? const PlaylistTarget.public(
                  PlaylistSearchHit(
                    globalCollectionId: 'public-4',
                    name: '示例收藏歌单',
                  ),
                )
              : const PlaylistTarget.library(playlist),
        ),
      );
      await tester.pumpAndSettle();

      final view = find.byType(PlaylistSongsView);
      Finder inside(Finder finder) =>
          find.descendant(of: view, matching: finder);
      final nav = inside(find.byType(glass.GlassAppBar));
      final chrome = inside(find.byType(KgScrollEdge));
      final controls = find.byKey(const ValueKey('playlist-playback-controls'));
      final fade = find.byKey(const ValueKey('playlist-scroll-boundary'));
      final scroll = tester
          .state<ScrollableState>(inside(find.byType(Scrollable)).first)
          .position;
      // In a short viewport the action row may not have been laid out yet.
      final initial = controls.evaluate().isEmpty
          ? null
          : tester.getRect(controls);
      if (initial != null) {
        expect(initial.top, greaterThan(tester.getRect(nav).bottom + 50));
      }
      expect(tester.widget<KgScrollEdge>(chrome).joinBelow, 0);

      for (final dy in [560.0, 850.0, 620.0]) {
        scroll.jumpTo(dy);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final area = tester.getRect(controls);
        expect(area.top, closeTo(tester.getRect(nav).bottom, 1));
        expect(area.bottom, closeTo(tester.getRect(fade).bottom, 1));
        expect(tester.widget<KgScrollEdge>(chrome).joinBelow, 1);
        final decoration =
            tester.widget<DecoratedBox>(fade).decoration as BoxDecoration;
        final tones = (decoration.gradient! as LinearGradient).colors;
        expect(tones.first.a, 1);
        expect(tones.last.a, scenario.solid ? 1 : 0);
        expect(find.text('播放全部').hitTestable(), findsOneWidget);
        expect(find.text('随机播放').hitTestable(), findsOneWidget);
      }

      // Measure pixels across the interior join, not an arbitrary toolbar color.
      final y = tester.getRect(controls).top.round();
      final base = KgColors.of(tester.element(chrome)).background;
      final unexpected = await tester.runAsync(() async {
        final render =
            frame.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await render.toImage();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          var visible = 0;
          for (var row = y - 4; row <= y + 3; row++) {
            for (var x = 26; x < 66; x++) {
              final i = (row * image.width + x) * 4;
              if ((bytes.getUint8(i) - (base.r * 255).round()).abs() > 2 ||
                  (bytes.getUint8(i + 1) - (base.g * 255).round()).abs() > 2 ||
                  (bytes.getUint8(i + 2) - (base.b * 255).round()).abs() > 2) {
                visible++;
              }
            }
          }
          return visible;
        } finally {
          image.dispose();
        }
      });
      expect(
        unexpected,
        0,
        reason: 'No song ink may show between the two pieces.',
      );

      await tester.tap(find.text('播放全部').hitTestable());
      await tester.pump();
      await tester.tap(find.text('随机播放').hitTestable());
      await tester.pump();
      expect(app.handler.playRequests.map((request) => request.order), [
        PlaybackOrder.sequential,
        PlaybackOrder.shuffle,
      ]);
      expect(app.handler.playRequests.first.song, same(songs.first));

      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      if (initial != null) expect(tester.getRect(controls), initial);
      expect(tester.widget<KgScrollEdge>(chrome).joinBelow, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
