import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/models/history_entry.dart';
import 'package:kgmusic/core/widgets/artwork_first_frame.dart';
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
}
