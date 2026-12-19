import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/artwork_first_frame.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/home/home_song_shelf.dart';

import 'support/controlled_artwork.dart';
import 'support/ui_app_harness.dart';

void main() {
  const slot = Key('cover-slot');
  const waiting = Key('placeholder');
  Widget surface(ControlledArtwork image, {bool reduced = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Center(
      child: SizedBox.square(
        key: slot,
        dimension: 120,
        child: ArtworkFirstFrame(
          source: image,
          placeholder: const ColoredBox(key: waiting, color: Colors.black12),
          filterQuality: FilterQuality.low,
        ),
      ),
    ),
  );

  testWidgets(
    'cold cover waits in place, then reveals; warm return is instant',
    (tester) async {
      final image = ControlledArtwork(Colors.blue);
      final fade = find.byType(FadeTransition);
      final presentation = find.byType(AnimatedOpacity);
      await tester.pumpWidget(surface(image));
      final geometry = tester.getRect(find.byKey(slot));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.widget<AnimatedOpacity>(presentation).opacity, 0);
      expect(find.byKey(waiting), findsOneWidget);

      image.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));
      expect(tester.widget<AnimatedOpacity>(presentation).opacity, 1);
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        inExclusiveRange(0, 1),
      );
      expect(tester.getRect(find.byKey(slot)), geometry);
      await tester.pumpAndSettle();
      expect(tester.widget<FadeTransition>(fade).opacity.value, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(surface(image));
      expect(presentation, findsNothing);
      expect(find.byKey(waiting), findsNothing);
      expect(tester.getRect(find.byKey(slot)), geometry);
    },
  );

  testWidgets(
    'failed cover remains stable and reduced motion skips the reveal',
    (tester) async {
      final failed = ControlledArtwork(Colors.orange);
      await tester.pumpWidget(surface(failed));
      final geometry = tester.getRect(find.byKey(slot));
      failed.fail();
      await tester.pumpAndSettle();
      expect(find.byKey(waiting), findsOneWidget);
      expect(tester.getRect(find.byKey(slot)), geometry);

      final image = ControlledArtwork(Colors.blue);
      await tester.pumpWidget(surface(image, reduced: true));
      expect(find.byKey(waiting), findsOneWidget);
      image.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(waiting), findsNothing);
      expect(find.byType(AnimatedOpacity), findsNothing);
      expect(tester.getRect(find.byKey(slot)), geometry);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('home reserves the recent shelf slot until the list arrives', (
    tester,
  ) async {
    final controller = StreamController<List<HistoryEntry>>.broadcast();
    final harness = await UiAppHarness.create();
    addTearDown(controller.close);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(harness.app(history: controller.stream));
    await tester.pumpAndSettle();
    final title = find.text('最近播放');
    final loading = find.ancestor(
      of: title,
      matching: find.byType(HomeSongShelfSkeleton),
    );
    final slot = tester.getRect(loading);

    controller.add([
      HistoryEntry(
        song: harness.handler.songs.first,
        playedAt: DateTime(2026),
        playCount: 1,
      ),
    ]);
    await tester.pumpAndSettle();
    final ready = find.ancestor(
      of: title,
      matching: find.byType(HomeSongShelf),
    );
    final rect = tester.getRect(ready);
    expect(rect.top, closeTo(slot.top, 1));
    expect(rect.height, closeTo(slot.height, 1));
    expect(find.byKey(const ValueKey('home-song:demo')), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  const first = Song(
    id: 'first',
    title: '第一首',
    artist: '歌手一',
    hashes: AudioHashes(standard: 'first'),
  );
  const next = Song(
    id: 'next',
    title: '第二首',
    artist: '歌手二',
    hashes: AudioHashes(standard: 'next'),
  );

  Future<UiAppHarness> openHome(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
  }) async {
    final harness = await UiAppHarness.create(songs: [first, next]);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 1024));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      harness.app(
        reduceMotion: false,
        theme: buildKgTheme(brightness: brightness),
      ),
    );
    await tester.pumpAndSettle();
    return harness;
  }

  void expectPlainMenuLabel(WidgetTester tester, String label) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(label).hitTestable(),
    );
    expect(paragraph.text.style?.decoration, TextDecoration.none);
    expect(paragraph.text.style?.fontSize, 17);
  }

  bool paints(RenderObject? object) {
    while (object != null) {
      switch (object) {
        case RenderOffstage(offstage: true):
        case RenderOpacity(opacity: 0):
          return false;
        case RenderAnimatedOpacity(:final opacity) when opacity.value == 0:
          return false;
      }
      object = object.parent;
    }
    return true;
  }

  Future<void> expectCoverHandoff(
    WidgetTester tester,
    Finder original,
    Future<void> Function() dismiss,
  ) async {
    final anchor = tester.widget<SongArtwork>(original);
    final source = tester.renderObject<RenderBox>(original);
    // Both components use the same art Widget, but render in separate trees.
    final copies = find.byWidget(anchor, skipOffstage: false);
    await dismiss();
    var movingFrames = 0;
    for (var frame = 0; frame < 35; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final overlayPaints = copies
          .evaluate()
          .map((element) => element.findRenderObject())
          .any(
            (render) => render != null && render != source && paints(render),
          );
      expect(
        paints(source),
        !overlayPaints,
        reason: 'Reverse frame $frame must have exactly one visible surface',
      );
      if (overlayPaints) movingFrames++;
    }
    expect(movingFrames, greaterThan(5));
    expect(paints(source), isTrue);
  }

  testWidgets('recommendation press stays in bounds; hold and swipe differ', (
    tester,
  ) async {
    final harness = await openHome(tester);
    final item = find.byKey(const ValueKey('daily-song:first'));
    final artwork = find.descendant(
      of: item,
      matching: find.byType(SongArtwork),
    );
    final original = tester.getRect(artwork);
    final press = await tester.startGesture(original.center);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 50));
    final held = tester.getRect(artwork);
    expect(held.width, lessThan(original.width));
    expect(held.intersect(original), held);

    await tester.pump(const Duration(milliseconds: 720));
    await tester.pumpAndSettle();
    await press.up();
    await tester.pumpAndSettle();
    expectPlainMenuLabel(tester, '添加到歌单');
    expect(harness.handler.playRequests, isEmpty);

    await expectCoverHandoff(
      tester,
      artwork,
      () => tester.tapAt(const Offset(5, 50)),
    );
    expect(find.text('添加到歌单'), findsNothing);
    expect(tester.getRect(artwork), original);

    await tester.tapAt(original.center);
    await tester.pumpAndSettle();
    expect(harness.handler.playRequests.single.song, first);

    await tester.dragFrom(original.center, const Offset(-115, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(artwork).left, lessThan(original.left));
    expect(find.text('添加到歌单'), findsNothing);
    expect(harness.handler.playRequests, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'recent caption plays; cover hold opens the shared song actions',
    (tester) async {
      final harness = await openHome(tester, brightness: Brightness.dark);
      final shelf = find.ancestor(
        of: find.text('最近播放'),
        matching: find.byType(HomeSongShelf),
      );
      final item = find.descendant(
        of: shelf,
        matching: find.byKey(const ValueKey('home-song:next')),
      );
      final caption = find.descendant(
        of: shelf,
        matching: find.text(next.title),
      );
      await tester.tap(caption);
      await tester.pumpAndSettle();
      expect(harness.handler.playRequests.single.song, next);

      final press = await tester.startGesture(tester.getCenter(item));
      await tester.pump(const Duration(milliseconds: 720));
      await tester.pumpAndSettle();
      await press.up();
      await tester.pumpAndSettle();
      expect(harness.handler.playRequests, hasLength(1));
      expectPlainMenuLabel(tester, '播放下一首');
      await expectCoverHandoff(
        tester,
        find.descendant(of: item, matching: find.byType(SongArtwork)),
        () => tester.tap(find.text('播放下一首').hitTestable()),
      );
      expect(harness.handler.queueEdits.single, (
        next,
        PlaybackQueuePlacement.next,
      ));
      expect(tester.takeException(), isNull);
    },
  );
}
