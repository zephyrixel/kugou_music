import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/player_ambience_cache.dart';

import 'support/controlled_artwork.dart';

void main() {
  testWidgets('frame count keeps animated files on the live path', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('kg-ambience-frames');
    addTearDown(() => dir.deleteSync(recursive: true));
    final animated = File.fromUri(dir.uri.resolve('animated.jpg'));
    final still = File.fromUri(dir.uri.resolve('still.cache'));
    final recognized = await tester.runAsync(() async {
      // A false JPEG suffix must not turn a two-frame GIF into a static cover.
      await animated.writeAsBytes(
        base64Decode(
          'R0lGODlhAgACAIEAAP8AAAAAAAAAAAAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQABwAAACwAAAAAAgACAAAIBgABCAQQEAAh+QQBBwABACwAAAAAAgACAIEAAP8AAAAAAAAAAAAIBgABCAQQEAA7',
        ),
      );
      await still.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPQj58IAAHgASDZwzleAAAAAElFTkSuQmCC',
        ),
      );
      return (
        await PlayerAmbienceCache.isStillLocalCover(animated.uri),
        await PlayerAmbienceCache.isStillLocalCover(still.uri),
        await PlayerAmbienceCache.isStillLocalCover(dir.uri.resolve('missing')),
      );
    });
    expect(recognized, (false, true, false));
  });

  testWidgets('background cache discards stale work and releases on pressure', (
    tester,
  ) async {
    final cache = PlayerAmbienceCache();
    addTearDown(cache.dispose);
    PlayerAmbienceKey keyFor(ControlledArtwork source, Size size) => (
      source: source,
      size: size,
      pixelRatio: 2,
      base: const Color(0xFF303032),
    );
    late final PlayerAmbienceKey first;
    late final PlayerAmbienceKey latest;
    const config = ImageConfiguration.empty;

    await tester.runAsync(() async {
      // Create the decode completers on the same real clock as the renderer.
      final old = ControlledArtwork(const Color(0xFFF88020));
      final current = ControlledArtwork(const Color(0xFF1B38C2));
      first = keyFor(old, const Size(52, 36));
      latest = keyFor(current, const Size(36, 52));
      cache.retain(first);
      cache.warm(first, config, canStart: () => true);
      // The original decode is still pending while the new target is queued.
      cache.retain(latest);
      cache.warm(latest, config, canStart: () => true);
      old.complete();
      current.complete();
      for (var i = 0; i < 200 && !cache.contains(latest); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(cache.contains(first), isFalse);
    expect(cache.contains(latest), isTrue);
    final image = cache.acquire(latest)!;
    addTearDown(image.dispose);
    expect((image.width, image.height), (72, 104));

    // Evicting the slot must not invalidate the displayed route's image.
    cache.didHaveMemoryPressure();
    expect(cache.acquire(latest), isNull);
    expect(
      await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ),
      isNotNull,
    );
  });
}
