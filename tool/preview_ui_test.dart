// Explicit visual review tool: flutter test tool/preview_ui_test.dart
// Writes screenshots, never compares them against a pixel-locked baseline.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_choice_tabs.dart';
import 'package:kgmusic/core/widgets/kg_form_group.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';
import 'package:kgmusic/features/auth/login_screen.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:kgmusic/features/settings/settings_screen.dart';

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
          await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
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

        Future<void> writeCanvas(String path, double pixelRatio) =>
            tester.runAsync(() async {
              final boundary =
                  canvas.currentContext!.findRenderObject()
                      as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: pixelRatio);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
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
          await writeCanvas(
            '${output.path}/${configuration.name}-$name.png',
            configuration.name == 'desktop' ? 1 : 2,
          );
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

        Finder settingsScroll() => find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first;

        void closeGlassMenu() {
          final menu = find.byKey(const ValueKey('glass-popup-bubble'));
          expect(menu, findsOneWidget);
          Navigator.of(tester.element(menu), rootNavigator: true).pop();
        }

        await capture('home');
        if (requireRefraction) {
          expect(
            tester
                .widgetList<BackdropFilter>(find.byType(BackdropFilter))
                .any(
                  (widget) =>
                      widget.filter.toString().contains('ImageFilter.shader'),
                ),
            isTrue,
            reason:
                'Preview must sample the real backdrop, not the blur fallback.',
          );
        }
        if (configuration.name == 'phone') {
          await tester.dragFrom(const Offset(195, 350), const Offset(0, -400));
          await capture('home-scrolled');
        }
        harness.router.go('/discover');
        await capture('discovery');
        harness.router.go('/radio');
        await capture('radio');
        harness.router.push<void>('/playlist', extra: playlist);
        await capture('playlist');
        if (configuration.name == 'phone' &&
            const bool.fromEnvironment('UI_MOTION')) {
          await tester.pumpWidget(
            harness.app(
              reduceMotion: false,
              theme: _reviewTheme(),
              builder: (context, child) =>
                  RepaintBoundary(key: canvas, child: child),
            ),
          );
          await tester.pumpAndSettle();
          final frames = Directory('${output.path}/motion');
          await tester.runAsync(() => frames.create(recursive: true));
          var frame = 0;
          Future<void> record(int count) async {
            for (var index = 0; index < count; index++) {
              await tester.pump(const Duration(milliseconds: 16));
              final number = (frame++).toString().padLeft(3, '0');
              await writeCanvas('${frames.path}/$number.png', 1);
            }
          }

          if (const bool.fromEnvironment('UI_DOCK_HANDOFF')) {
            harness.router.go('/');
            await tester.pumpAndSettle();
            final expand = find.byTooltip('展开导航').hitTestable();
            if (expand.evaluate().isNotEmpty) {
              await tester.tap(expand);
              await tester.pumpAndSettle();
            }
            Offset tab(String name) =>
                tester.getCenter(find.byTooltip(name).hitTestable());
            await record(5);
            await tester.tap(find.byTooltip('资料库').hitTestable());
            await record(25);
            await tester.tap(find.byTooltip('首页').hitTestable());
            await record(24);
            if (const bool.fromEnvironment('UI_DOCK_WIGGLE')) {
              final finger = await tester.startGesture(tab('首页'));
              await record(9);
              final raised = find.byKey(const ValueKey('tab-lens-refraction'));
              if (requireRefraction) expect(raised, findsOneWidget);
              if (const bool.fromEnvironment('UI_REQUIRE_DOCK_FALLBACK')) {
                expect(raised, findsNothing);
              }
              var step = 0;
              for (final (delta, count) in [
                (14.0, 10),
                (-16.0, 8),
                (19.0, 8),
                (-13.0, 10),
              ]) {
                for (var move = 0; move < count; move++) {
                  await finger.moveBy(
                    Offset(delta, 0),
                    timeStamp: Duration(milliseconds: 144 + ++step * 16),
                  );
                  await record(1);
                }
              }
              await record(12);
              expect(
                harness.router.routeInformationProvider.value.uri.path,
                '/',
              );
              if (requireRefraction) expect(raised, findsOneWidget);
              await finger.cancel();
              await record(30);
              expect(
                harness.router.routeInformationProvider.value.uri.path,
                '/',
              );
              expect(raised, findsNothing);
              expect(tester.takeException(), isNull);
              await tester.pumpWidget(const SizedBox.shrink());
              await harness.dispose();
              continue;
            }
            for (final cancel in [false, true]) {
              final start = tab('首页');
              final end = tab('资料库');
              final drag = await tester.startGesture(start);
              for (var step = 1; step <= 14; step++) {
                final progress = Curves.easeInOut.transform(step / 15);
                await drag.moveTo(
                  Offset.lerp(start, end, progress)!,
                  timeStamp: Duration(milliseconds: step * 16),
                );
                await record(1);
              }
              // Sample the last held frame, the release frame, and recovery.
              await record(4);
              if (cancel) {
                await drag.cancel();
              } else {
                await drag.up();
              }
              await record(27);
              expect(
                harness.router.routeInformationProvider.value.uri.path,
                cancel ? '/' : '/library',
              );
              if (!cancel) {
                await tester.tap(find.byTooltip('首页').hitTestable());
                await record(26);
              }
            }
            final mini = find.byType(MiniPlayer);
            final expanded = tester.getRect(mini);
            final instance = tester.element(mini);
            final scroll = await tester.startGesture(const Offset(195, 360));
            for (var step = 0; step < 7; step++) {
              await scroll.moveBy(const Offset(0, -14));
              await record(1);
            }
            expect(tester.getRect(mini).top, greaterThan(expanded.top));
            for (var step = 0; step < 6; step++) {
              await scroll.moveBy(const Offset(0, 13));
              await record(1);
            }
            await scroll.up();
            await record(25);
            expect(tester.getRect(mini).top, closeTo(expanded.top, 1));
            expect(tester.element(mini), same(instance));
            final down = await tester.startGesture(const Offset(195, 360));
            for (var step = 0; step < 14; step++) {
              await down.moveBy(const Offset(0, -15));
              await record(1);
            }
            await down.up();
            await record(25);
            await tester.tap(find.byTooltip('展开导航').hitTestable());
            await record(25);
            expect(find.byTooltip('下一首').hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await harness.dispose();
            continue;
          }

          final open = find.byKey(const ValueKey('mini-player-open'));
          if (const bool.fromEnvironment('UI_PLAYER_RETURN')) {
            final close = find.byTooltip('收起播放器');
            final grabber = find.byKey(const ValueKey('player-grabber'));
            Future<void> enter() async {
              await tester.tap(open);
              await tester.pumpAndSettle();
              expect(find.byType(PlayerScreen), findsOneWidget);
              await record(5);
            }

            await enter();
            await tester.tap(close);
            await record(36);
            expect(find.byType(PlayerScreen), findsNothing);

            await enter();
            final wrist = await tester.startGesture(tester.getCenter(grabber));
            for (var step = 1; step <= 13; step++) {
              await wrist.moveBy(
                const Offset(0, 13),
                timeStamp: Duration(milliseconds: step * 16),
              );
              await record(1);
            }
            for (var step = 14; step <= 19; step++) {
              await wrist.moveBy(
                const Offset(0, -12),
                timeStamp: Duration(milliseconds: step * 16),
              );
              await record(1);
            }
            await wrist.cancel();
            await record(33);
            expect(find.byType(PlayerScreen), findsOneWidget);

            final slow = await tester.startGesture(tester.getCenter(grabber));
            for (var step = 1; step <= 17; step++) {
              await slow.moveBy(
                const Offset(0, 15),
                timeStamp: Duration(milliseconds: step * 20),
              );
              await record(1);
            }
            await slow.up(timeStamp: const Duration(milliseconds: 370));
            await record(36);
            expect(find.byType(PlayerScreen), findsNothing);

            await enter();
            final flick = await tester.startGesture(tester.getCenter(grabber));
            for (var step = 1; step <= 5; step++) {
              await flick.moveBy(
                const Offset(0, 36),
                timeStamp: Duration(milliseconds: step * 16),
              );
              await record(1);
            }
            await flick.up(timeStamp: const Duration(milliseconds: 83));
            await record(35);
            expect(find.byType(PlayerScreen), findsNothing);
            expect(open.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await harness.dispose();
            continue;
          }

          await record(8);
          final press = await tester.startGesture(tester.getCenter(open));
          await record(9);
          await press.cancel();
          await record(17);
          await tester.tap(open);
          await record(34);
          if (const bool.fromEnvironment('UI_PLAYER_HANDOFF')) {
            final grabber = find.byKey(const ValueKey('player-grabber'));
            final cancelDrag = await tester.startGesture(
              tester.getCenter(grabber),
            );
            for (var index = 0; index < 12; index++) {
              await cancelDrag.moveBy(const Offset(0, 12));
              await record(1);
            }
            await cancelDrag.cancel();
            await record(34);
            expect(find.byType(PlayerScreen), findsOneWidget);
            await tester.tap(find.byTooltip('收起播放器'));
            await record(34);
            expect(find.byType(PlayerScreen), findsNothing);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await harness.dispose();
            continue;
          }
          final more = find.byTooltip('更多播放操作');
          await tester.tap(more);
          await record(5);
          closeGlassMenu();
          await record(28);
          await tester.pumpAndSettle();
          await tester.tap(more);
          await record(25);
          Navigator.of(tester.element(more), rootNavigator: true).pop();
          await record(16);
          final quality = find.byTooltip('切换播放音质');
          await tester.tap(quality);
          await record(22);
          Navigator.of(tester.element(quality), rootNavigator: true).pop();
          await record(15);
          final bar = tester.getRect(find.byType(Slider).first);
          final drag = await tester.startGesture(
            Offset(bar.left + bar.width * 0.25, bar.center.dy),
          );
          for (var index = 1; index <= 12; index++) {
            await drag.moveTo(
              Offset(
                bar.left + bar.width * (0.25 + index * 0.04),
                bar.center.dy,
              ),
            );
            await record(1);
          }
          await drag.up();
          await record(12);
          await tester.tap(find.byTooltip('歌词'));
          await record(20);
          await tester.tap(find.byTooltip('收起播放器'));
          await record(30);
          await tester.pumpAndSettle();
          final songAction = find.byTooltip('更多操作').first;
          final songRow = find
              .ancestor(of: songAction, matching: find.byType(ListTile))
              .first;
          await Scrollable.ensureVisible(
            tester.element(songRow),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          final hold = await tester.startGesture(tester.getCenter(songRow));
          await tester.pump(const Duration(milliseconds: 500));
          await record(22);
          await hold.up();
          closeGlassMenu();
          await record(17);
          await tester.pumpAndSettle();
          harness.router.go('/');
          await tester.pumpAndSettle();
          final expand = find.byTooltip('展开导航').hitTestable();
          if (expand.evaluate().isNotEmpty) {
            await tester.tap(expand);
            await tester.pumpAndSettle();
          }
          await record(8);
          final scroll = await tester.startGesture(const Offset(195, 370));
          for (var index = 0; index < 15; index++) {
            await scroll.moveBy(const Offset(0, -14));
            await record(1);
          }
          await scroll.up();
          await record(27);
          await tester.tap(expand);
          await record(27);
          await tester.pumpAndSettle();
          harness.router.go('/library');
          await tester.pumpAndSettle();
          final create = find.byTooltip('创建歌单');
          await Scrollable.ensureVisible(tester.element(create));
          await tester.pumpAndSettle();
          await tester.tap(create);
          await record(27);
          await tester.tap(find.text('创建').last);
          await record(16);
          await tester.enterText(find.byType(TextFormField), '午后');
          await record(14);
          await tester.tap(find.text('取消'));
          await record(22);
          await tester.pumpAndSettle();
          harness.router.push<void>('/account/settings');
          await tester.pumpAndSettle();
          await tapRevealed(find.text('清理临时缓存'), scrollable: settingsScroll());
          await record(23);
          await tester.tap(find.text('取消'));
          await record(20);
          await tester.pumpAndSettle();
          harness.router.go('/library');
          await tester.pumpAndSettle();
          harness.router.push<void>('/playlist', extra: playlist);
          await tester.pumpAndSettle();
          await tester.pumpWidget(
            harness.app(
              theme: _reviewTheme(),
              builder: (context, child) =>
                  RepaintBoundary(key: canvas, child: child),
            ),
          );
          await tester.pumpAndSettle();
        }
        {
          await tester.longPress(find.byTooltip('下一首'));
          await capture('queue');
          Navigator.of(
            tester.element(find.text('播放队列')),
            rootNavigator: true,
          ).pop();
          await tester.pumpAndSettle();
        }
        harness.router.push<void>('/player');
        await capture('player');
        final playerMore = find.byTooltip('更多播放操作');
        await tapRevealed(playerMore);
        await capture('player-menu');
        closeGlassMenu();
        await tester.pumpAndSettle();
        final playerQuality = find.byTooltip('切换播放音质');
        await tapRevealed(playerQuality);
        await capture('player-quality');
        closeGlassMenu();
        await tester.pumpAndSettle();
        await tapRevealed(find.byTooltip('歌词'));
        await capture('lyrics');
        await tapRevealed(find.byTooltip('播放队列'));
        await capture('inline-queue');
        expect(find.text('待播清单'), findsOneWidget);
        final shuffle = find.byTooltip('随机播放');
        final face = tester.getSize(shuffle);
        final target = tester.getSize(
          find.ancestor(of: shuffle, matching: find.byType(IconButton)),
        );
        expect(face.width, closeTo(72, 0.001));
        expect(face.height, closeTo(38, 0.001));
        expect(target.height, greaterThanOrEqualTo(48));
        harness.router.go('/library');
        await capture('library');
        await Scrollable.ensureVisible(
          tester.element(find.byTooltip('创建歌单')),
          alignment: 0.25,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('创建歌单'));
        await capture('playlist-dialog');
        await tester.tap(find.text('创建').last);
        await capture('playlist-dialog-error');
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        harness.router.push<void>('/account/settings');
        await capture('settings');
        await tapRevealed(find.text('清理临时缓存'), scrollable: settingsScroll());
        await capture('settings-confirmation');
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        final settingsList = tester.state<ScrollableState>(settingsScroll());
        settingsList.position.jumpTo(0);
        await tester.pumpAndSettle();
        await tapRevealed(find.text('默认播放音质'));
        await capture('quality');
        final settingsSheet = find.byType(BottomSheet);
        expect(settingsSheet, findsOneWidget);
        Navigator.of(tester.element(settingsSheet), rootNavigator: true).pop();
        await tester.pumpAndSettle();
        {
          harness.router.go('/search');
          await capture('search-browse');
          await tester.enterText(find.byType(TextField), '海');
          await tester.pump(const Duration(milliseconds: 500));
          FocusManager.instance.primaryFocus?.unfocus();
          await capture('search');
          final action = find.byTooltip('更多操作').first;
          final row = find
              .ancestor(of: action, matching: find.byType(ListTile))
              .first;
          await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
          await tester.pumpAndSettle();
          expect(row.hitTestable(), findsOneWidget);
          await tester.longPressAt(tester.getCenter(row));
          await capture('song-menu');
          closeGlassMenu();
          await tester.pumpAndSettle();
          await tester.tap(find.text('歌单'));
          await capture('search-playlists');
          harness.router.push<void>('/account');
          await capture('account');
          harness.router.push<void>('/account/logs');
          await capture('logs');
          final levelChoice = find.text('记录等级').first;
          if (levelChoice.hitTestable().evaluate().isNotEmpty) {
            await tester.tap(levelChoice);
            await capture('logs-level-picker');
            if (find
                .byKey(const ValueKey('glass-popup-bubble'))
                .evaluate()
                .isNotEmpty) {
              closeGlassMenu();
            } else {
              await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            }
            await tester.pumpAndSettle();
          }
          harness.auth.present(AuthStatus.booting);
          await capture('launch');
          harness.auth.present(AuthStatus.guest);
          await capture('login');
          await tapRevealed(
            find.text('登录'),
            scrollable: find
                .descendant(
                  of: find.byType(LoginScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await capture('login-validation');
          harness.auth.present(
            AuthStatus.expired,
            notice: '本机登录信息已失效或与当前设备不匹配，请重新登录。',
          );
          await capture('login-expired');
          if (configuration.name == 'phone') {
            final navigator = Navigator.of(
              tester.element(find.text('登录 KGMusic')),
              rootNavigator: true,
            );
            navigator.push<void>(
              MaterialPageRoute(builder: (_) => const _ComponentStates()),
            );
            await capture('components');
            navigator.pop();
            await tester.pumpAndSettle();
          }
        }
        // The reduced-motion path must leave neither a ghost full-screen player
        // nor an overlay intercepting routes once playback UI has been replaced.
        if (configuration.name == 'phone') {
          expect(find.byType(MiniPlayer), findsNothing);
          expect(find.byType(PlayerScreen), findsNothing);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await harness.dispose();
      }
    } finally {
      debugDisableShadows = disableShadows;
    }
  });
}

// Test bindings replace unspecified fonts with Ahem. Supply the review font to
// both content and component typography without changing the production theme.
ThemeData _reviewTheme() {
  const dark = bool.fromEnvironment('UI_REVIEW_DARK');
  final theme = buildKgTheme(
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  TextStyle font(TextStyle? style) =>
      (style ?? const TextStyle()).copyWith(fontFamily: 'ReviewFont');
  ButtonStyle? button(ButtonStyle? style) => style?.copyWith(
    textStyle: WidgetStateProperty.resolveWith(
      (states) => font(style.textStyle?.resolve(states)),
    ),
  );
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamily: 'ReviewFont'),
    primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: 'ReviewFont'),
    appBarTheme: theme.appBarTheme.copyWith(
      titleTextStyle: font(theme.appBarTheme.titleTextStyle),
      toolbarTextStyle: font(theme.appBarTheme.toolbarTextStyle),
    ),
    navigationRailTheme: theme.navigationRailTheme.copyWith(
      selectedLabelTextStyle: font(
        theme.navigationRailTheme.selectedLabelTextStyle,
      ),
      unselectedLabelTextStyle: font(
        theme.navigationRailTheme.unselectedLabelTextStyle,
      ),
    ),
    dialogTheme: theme.dialogTheme.copyWith(
      titleTextStyle: font(theme.dialogTheme.titleTextStyle),
      contentTextStyle: font(theme.dialogTheme.contentTextStyle),
    ),
    listTileTheme: theme.listTileTheme.copyWith(
      titleTextStyle: font(theme.listTileTheme.titleTextStyle),
      subtitleTextStyle: font(theme.listTileTheme.subtitleTextStyle),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: button(theme.filledButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(theme.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button(theme.textButtonTheme.style),
    ),
    snackBarTheme: theme.snackBarTheme.copyWith(
      contentTextStyle: font(theme.snackBarTheme.contentTextStyle),
    ),
  );
}

// An explicit review surface, never registered as an application route.
class _ComponentStates extends StatelessWidget {
  const _ComponentStates();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('组件状态预览')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('操作与选择'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: () {}, child: const Text('播放全部')),
              const FilledButton(onPressed: null, child: Text('暂不可用')),
              OutlinedButton(onPressed: () {}, child: const Text('重试')),
              const OutlinedButton(onPressed: null, child: KgBusyIndicator()),
            ],
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: KgChoiceTabs<int>(
              options: const {0: '封面', 1: '歌词'},
              value: 0,
              pill: true,
              onChanged: (_) {},
            ),
          ),
          const SizedBox(height: 24),
          KgFormGroup(
            children: [
              TextField(
                decoration: kgFormInput(
                  context,
                  label: '歌单名称',
                  hint: '为歌单取个名字',
                ),
              ),
              TextField(
                decoration: kgFormInput(context, label: '简介', error: '请输入歌单简介'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('内容加载'),
          const SizedBox(height: 8),
          const KgSongListSkeleton(rows: 2),
          const SizedBox(height: 16),
          const KgEntrance(
            child: KgEmptyView('没有找到匹配结果', icon: Icons.search_off_rounded),
          ),
        ],
      ),
    ),
  );
}
