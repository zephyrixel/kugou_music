// Explicit visual review tool: flutter test tool/preview_ui_test.dart
// Writes screenshots, never compares them against a pixel-locked baseline.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';
import 'package:kgmusic/features/player/player_screen.dart';

import '../test/support/ui_app_harness.dart';

void main() {
  testWidgets('render UI review with sample data', (tester) async {
    final disableShadows = debugDisableShadows;
    debugDisableShadows = false;
    try {
      const outputPath = String.fromEnvironment(
        'UI_REVIEW_DIR',
        defaultValue: 'build/ui-review',
      );
      const artworkPath = String.fromEnvironment(
        'UI_ARTWORK_DIR',
        defaultValue: 'build/ui-review/artwork',
      );
      const fontPath = String.fromEnvironment(
        'UI_FONT',
        defaultValue: '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
      );
      const requireRefraction = bool.fromEnvironment('UI_REQUIRE_REFRACTION');
      if (requireRefraction) {
        expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
      }
      final output = Directory(outputPath).absolute;
      await tester.runAsync(() async {
        if (requireRefraction) {
          // 1.31.0 asks for its own package shaders without a namespace
          // under flutter test, unlike release builds. Alias only the
          // already compiled package assets in the generated test bundle.
          final testAssets = Platform.environment['UNIT_TEST_ASSETS'];
          if (testAssets == null) {
            throw StateError('Test asset directory missing');
          }
          final aliases = Directory('$testAssets/shaders');
          await aliases.create(recursive: true);
          for (final shader in [
            'liquid_glass_geometry_blended.frag',
            'liquid_glass_render.frag',
          ]) {
            await File(
              '$testAssets/packages/liquid_glass_widgets/shaders/$shader',
            ).copy('${aliases.path}/$shader');
          }
        }
        await output.create(recursive: true);
        final font = File(fontPath);
        if (await font.exists()) {
          final bytes = await font.readAsBytes();
          for (final family in ['ReviewFont']) {
            await (FontLoader(
              family,
            )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
          }
        }
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
        await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(
              rootBundle.load(
                'packages/cupertino_icons/assets/CupertinoIcons.ttf',
              ),
            ))
            .load();
      });
      final covers = ['forest', 'sea', 'mountain'].map((name) {
        final file = File('$artworkPath/$name.jpg').absolute;
        return file.existsSync() ? file.uri.toString() : null;
      }).toList();
      const titles = [
        '山海之间',
        '海风吹过的夏天',
        '在夜色里',
        '慢慢',
        '沿海公路',
        '晚风',
        '城市的另一面',
        '温柔的回声',
        '日落以后',
      ];
      final songs = List.generate(
        titles.length,
        (index) => Song(
          id: 'preview-$index',
          title: titles[index],
          artist: ['陈屿', '林间回声', '白日漫游'][index % 3],
          album: '沿途的风景',
          artworkUrl: covers[index % 3],
          durationSecs: 240,
          hashes: AudioHashes(standard: 'preview-$index'),
        ),
      );
      final playlists = List.generate(
        4,
        (index) => Playlist(
          name: ['适合散步的声音', '夜晚的独处时间', '沿海公路', '周末慢慢听'][index],
          localId: 'preview-list-$index',
          isPrivate: index == 1,
          isMyFavorite: false,
          isDefaultCollect: false,
          count: songs.length,
          creatorName: '听风',
          artworkUrl: covers[index % 3],
        ),
      );
      final playlist = PlaylistTarget.public(
        PlaylistSearchHit(
          name: '沿海公路',
          globalCollectionId: 'preview',
          creatorName: '听风',
          intro: '把步调放慢一点。收集适合散步、看海和独处时听的歌，让音乐陪伴沿途的风景。',
          artworkUrl: covers[1],
          songCount: songs.length,
        ),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(tester.view.resetDevicePixelRatio);
      const reviewLayout = String.fromEnvironment('UI_REVIEW_LAYOUT');

      for (final configuration in [
        (name: 'phone', size: const Size(390, 844), scale: 1.0),
        (name: 'narrow', size: const Size(320, 568), scale: 1.0),
        (name: 'narrow-large-text', size: const Size(320, 568), scale: 2.0),
        (name: 'large-text', size: const Size(390, 844), scale: 2.0),
        (name: 'landscape', size: const Size(844, 390), scale: 1.0),
        (name: 'desktop', size: const Size(1280, 800), scale: 1.0),
      ]) {
        if (reviewLayout.isNotEmpty && reviewLayout != configuration.name) {
          continue;
        }
        final pixelRatio = configuration.name == 'desktop' ? 1.0 : 2.0;
        // The glass renderer interleaves physical texture rows. Rendering at
        // a different scale from the view can expose the interleave in PNGs.
        tester.view.devicePixelRatio = pixelRatio;
        await tester.binding.setSurfaceSize(configuration.size);
        final harness = await UiAppHarness.create(
          songs: songs,
          playlists: playlists,
        );
        if (const bool.fromEnvironment('UI_GLASS_SOLID')) {
          await harness.settings.setReduceTransparency(true);
        }
        final canvas = GlobalKey();
        await tester.pumpWidget(
          harness.app(
            textScale: configuration.scale,
            theme: _reviewTheme(),
            builder: (context, child) =>
                RepaintBoundary(key: canvas, child: child),
          ),
        );

        Future<void> writeCanvas(String path) => tester.runAsync(() async {
          final boundary =
              canvas.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: pixelRatio);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(path).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });

        Future<void> capture(String name) async {
          await tester.pumpAndSettle();
          // IO and image decode complete on the real clock; Image widgets then
          // consume their callbacks on the test clock. Alternate both until ready.
          for (var attempt = 0; attempt < 40; attempt++) {
            final pending = tester
                .widgetList<RawImage>(find.byType(RawImage))
                .any((image) => image.image == null);
            if (!pending) break;
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await writeCanvas('${output.path}/${configuration.name}-$name.png');
        }

        Future<void> tapRevealed(Finder target, {Finder? scrollable}) async {
          if (scrollable != null && target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              target,
              160,
              scrollable: scrollable,
            );
          }
          await Scrollable.ensureVisible(
            tester.element(target),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget);
          await tester.tap(target);
        }

        await capture('home');
        if (requireRefraction) {
          expect(find.byType(glass.AdaptiveGlass), findsWidgets);
        }
        for (final (path, name) in [
          ('/discover', 'discover'),
          ('/radio', 'radio'),
          ('/library', 'library'),
          ('/search', 'search'),
          ('/account', 'account'),
          ('/account/settings', 'settings'),
          ('/account/logs', 'logs'),
        ]) {
          harness.router.go(path);
          await capture(name);
        }
        harness.router.push<void>('/playlist', extra: playlist);
        await capture('playlist');
        harness.router.go('/');
        if (configuration.name == 'phone') {
          await tester.pumpAndSettle();
          await tester.dragFrom(const Offset(190, 350), const Offset(0, -440));
          await capture('home-inline-dock');
          harness.router.go('/library');
          await capture('library-before-modal');
          final create = find.byTooltip('创建歌单');
          if (create.evaluate().isNotEmpty) {
            await tapRevealed(create);
            await capture('playlist-sheet');
            await tester.tap(find.text('取消'));
            await tester.pumpAndSettle();
          }
        }
        harness.router.push<void>('/player');
        await tester.pumpAndSettle();
        if (covers.first != null) {
          final cover = find.descendant(
            of: find.byType(PlayerScreen),
            matching: find.byType(RawImage),
          );
          for (
            var attempt = 0;
            attempt < 40 && cover.evaluate().isEmpty;
            attempt++
          ) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(
            cover,
            findsWidgets,
            reason: 'The supplied player cover decoded.',
          );
        }
        await capture('player');
        if (configuration.name == 'phone') {
          await tapRevealed(find.byTooltip('更多播放操作'));
          await capture('player-menu');
          expect(find.byType(glass.GlassMenuItem), findsWidgets);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          await tapRevealed(find.byTooltip('歌词'));
          await capture('lyrics');
          await tapRevealed(find.byTooltip('播放队列'));
          await capture('queue');
        }
        harness.auth.present(AuthStatus.guest);
        await capture('login');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await harness.dispose();
      }
    } finally {
      debugDisableShadows = disableShadows;
    }
  });
}

// Use a CJK font in the binding's fixture; production uses system fonts.
ThemeData _reviewTheme() {
  const dark = bool.fromEnvironment('UI_REVIEW_DARK');
  final theme = buildKgTheme(
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamily: 'ReviewFont'),
    primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: 'ReviewFont'),
  );
}
