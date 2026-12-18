import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/widgets/artwork_first_frame.dart';
import 'package:kgmusic/features/playlists/playlist_header.dart';
import 'package:kgmusic/features/playlists/playlist_scaffold.dart';

import 'support/ui_app_harness.dart';

Future<String> _writeCover(Directory dir, String filename, Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(color, BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(64, 64);
  final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  image.dispose();
  picture.dispose();
  final path = File('${dir.path}/$filename.png');
  await path.writeAsBytes(png.buffer.asUint8List());
  return path.uri.toString();
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('playlist art blends into the list in ${brightness.name}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dir = Directory.systemTemp.createTempSync('kg-playlist-art');
      addTearDown(() => dir.deleteSync(recursive: true));
      final art = (await tester.runAsync(
        () => _writeCover(dir, 'red', const Color(0xFFFF2400)),
      ))!;
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      final view = GlobalKey();
      await tester.pumpWidget(
        harness.app(
          theme: buildKgTheme(brightness: brightness),
          builder: (_, child) => RepaintBoundary(key: view, child: child),
        ),
      );
      await tester.pumpAndSettle();

      void open(String id, String? artwork) => harness.router.go(
        '/playlist',
        extra: PlaylistTarget.library(
          Playlist(
            localId: id,
            name: '本地测试歌单',
            isPrivate: true,
            isMyFavorite: false,
            isDefaultCollect: false,
            artworkUrl: artwork,
            count: harness.handler.songs.length,
          ),
        ),
      );

      final header = find.byType(PlaylistHeader);
      final artwork = find.descendant(
        of: header,
        matching: find.byType(ArtworkFirstFrame),
      );

      Future<void> openAndDecode(
        String id,
        String artworkUri, {
        required bool succeeded,
      }) async {
        final decoded = await tester.runAsync(() async {
          // Start the route's actual FileImage work in the real async zone,
          // then wait on the same image stream the painted cover uses.
          open(id, artworkUri);
          await tester.pump();
          final element = tester.element(artwork.first);
          final source = tester.widget<ArtworkFirstFrame>(artwork.first).source;
          var loaded = true;
          await precacheImage(
            source,
            element,
            onError: (_, _) => loaded = false,
          );
          return loaded;
        });
        expect(decoded, succeeded, reason: 'real image decode for $id');
        await tester.pumpAndSettle();
      }

      Future<List<Color>> sample(List<Offset> points) async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(view),
        );
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final rgba = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            return points.map((point) {
              final pixel =
                  4 * (point.dy.round() * image.width + point.dx.round());
              return Color.fromARGB(
                255,
                rgba.getUint8(pixel),
                rgba.getUint8(pixel + 1),
                rgba.getUint8(pixel + 2),
              );
            }).toList();
          } finally {
            image.dispose();
          }
        }))!;
      }

      await openAndDecode('valid', art, succeeded: true);
      final bounds = tester.getRect(header);
      final swatch = bounds.topLeft + Offset(36, bounds.height * .35);
      final seam = bounds.bottomLeft + const Offset(36, -2);
      final background = KgColors.forBrightness(brightness).background;
      final [ambient, fade, below] = await sample([
        swatch,
        seam,
        seam + const Offset(0, 4),
      ]);
      expect(ambient, isNot(background));
      expect(ambient.r, greaterThan(ambient.g));
      expect(fade.r, closeTo(background.r, 1 / 255));
      expect(fade.g, closeTo(background.g, 1 / 255));
      expect(fade.b, closeTo(background.b, 1 / 255));
      expect(below, background);
      final layers = tester.widgetList<ArtworkFirstFrame>(
        find.descendant(of: header, matching: find.byType(ArtworkFirstFrame)),
      );
      expect(layers.length, 2);
      expect(layers.first.source, layers.last.source);
      expect(find.byType(PlaylistSongsView), findsOneWidget);
      expect(find.text('播放全部').hitTestable(), findsOneWidget);

      await openAndDecode(
        'invalid',
        dir.uri.resolve('missing.png').toString(),
        succeeded: false,
      );
      expect(tester.getRect(header), bounds);
      expect((await sample([swatch])).single, background);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text keeps playlist actions usable on a narrow screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 680));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app(textScale: 2.2));
    harness.router.go(
      '/playlist',
      extra: const PlaylistTarget.library(
        Playlist(
          localId: 'large',
          name: '海风吹来的日子，这是一段很长的歌单名称',
          isPrivate: true,
          isMyFavorite: false,
          isDefaultCollect: false,
          intro: '在音乐声里找到新的节奏。这是一段很长很长的介绍。',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final header = find.byType(PlaylistHeader);
    expect(header, findsOneWidget);
    final action = find.text('播放全部');
    final playlistView = find.byType(PlaylistSongsView);
    final scroll = find
        .descendant(of: playlistView, matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(action, 180, scrollable: scroll);
    await Scrollable.ensureVisible(tester.element(action), alignment: 0.4);
    await tester.pumpAndSettle();
    expect(action.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
