import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/animated_branch_container.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/app/navigation_focus_policy.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/artwork_backdrop.dart';
import 'package:kgmusic/core/widgets/kg_marquee_text.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/features/home/discover_sections.dart';
import 'package:kgmusic/features/home/home_song_shelf.dart';
import 'package:kgmusic/features/playlists/playlist_header.dart';

import 'support/ui_app_harness.dart';

void main() {
  const song = Song(
    id: 'song:responsive',
    title: '一首标题非常长但仍然需要正确省略而不能挤压操作按钮的歌曲',
    artist: '歌手名称同样很长',
    album: '测试专辑',
    durationSecs: 245,
    hashes: AudioHashes(standard: 'hash'),
  );

  testWidgets('首页精选在窄屏、大字和减少动画模式下无溢出', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _testApp(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(12),
              child: DailyRecommendationHero(
                songs: [song],
                loading: false,
                failed: false,
                onRetry: _noop,
                onSongTap: null,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('首页精选露出下一张并播放实际选中的歌曲', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const second = Song(
      id: 'second',
      title: '真实的下一首',
      hashes: AudioHashes(standard: 'second-hash'),
    );
    Song? selected;
    await tester.pumpWidget(
      await _testShelfApp(
        Scaffold(
          body: DailyRecommendationHero(
            songs: const [song, second],
            loading: false,
            failed: false,
            onRetry: _noop,
            onSongTap: (song) => selected = song,
          ),
        ),
      ),
    );
    final firstCard = find.byKey(const ValueKey('daily-song:song:responsive'));
    final secondCard = find.byKey(const ValueKey('daily-song:second'));
    expect(
      tester.getRect(secondCard).left,
      greaterThan(tester.getRect(firstCard).right),
    );
    expect(secondCard.hitTestable(at: Alignment.centerLeft), findsOneWidget);
    await tester.drag(
      find.byKey(const PageStorageKey('daily-song')),
      const Offset(-160, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(secondCard);
    expect(selected, same(second));
    expect(tester.takeException(), isNull);
  });

  testWidgets('首页歌曲卡片架在窄屏可点击且不溢出', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Song? selected;

    await tester.pumpWidget(
      await _testShelfApp(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeSongShelf(
              title: '喜欢这首歌的TA也喜欢',
              subtitle: '根据你的收听持续发现',
              songs: const [song],
              scrollKey: 'test',
              onSongTap: (value) => selected = value,
              onPlayAll: _noop,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('home-song:song:responsive')));
    expect(selected, song);
    expect(tester.takeException(), isNull);
  });

  testWidgets('首页歌曲卡片架始终从屏幕左侧开始', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const secondSong = Song(
      id: 'song:second',
      title: '第二首歌',
      hashes: AudioHashes(standard: 'second-hash'),
    );

    await tester.pumpWidget(
      await _testShelfApp(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: HomeSongShelf(
              title: '方向测试',
              songs: const [song, secondSong],
              scrollKey: 'direction-test',
              onSongTap: (_) {},
            ),
          ),
        ),
      ),
    );

    final firstLeft = tester
        .getTopLeft(find.byKey(const ValueKey('home-song:song:responsive')))
        .dx;
    final secondLeft = tester
        .getTopLeft(find.byKey(const ValueKey('home-song:song:second')))
        .dx;
    expect(firstLeft, lessThan(secondLeft));
    expect(tester.takeException(), isNull);
  });

  testWidgets('滚动文本只在溢出时创建无缝循环内容', (tester) async {
    await tester.binding.setSurfaceSize(const Size(180, 80));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const longText = '这是一段需要无缝循环展示的超长歌曲标题';

    await tester.pumpWidget(
      _testApp(
        const Scaffold(
          body: Center(
            child: SizedBox(
              width: 100,
              child: KgMarqueeText(longText, startDelay: Duration.zero),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final before = tester.getTopLeft(find.text(longText).first).dx;
    await tester.pump(const Duration(milliseconds: 300));
    final after = tester.getTopLeft(find.text(longText).first).dx;

    expect(find.text(longText), findsNWidgets(2));
    expect(after, lessThan(before));
    expect(tester.takeException(), isNull);
  });

  testWidgets('减少动画模式下滚动文本退化为单份静态文本', (tester) async {
    const longText = '这是一段在减少动画模式下保持静态的超长歌曲标题';
    await tester.pumpWidget(
      _testApp(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: SizedBox(width: 100, child: KgMarqueeText(longText)),
            ),
          ),
        ),
      ),
    );

    expect(find.text(longText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('未溢出的滚动文本只渲染一份内容', (tester) async {
    await tester.pumpWidget(
      _testApp(
        const Scaffold(body: SizedBox(width: 240, child: KgMarqueeText('短标题'))),
      ),
    );

    expect(find.text('短标题'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('氛围背景复用已解码图片，没有图片时不创建滤镜', (tester) async {
    await tester.pumpWidget(
      _testApp(
        const SizedBox.expand(
          child: ArtworkBackdrop(image: null, base: Colors.black),
        ),
      ),
    );
    expect(find.byType(ImageFiltered), findsNothing);

    final bounded = ResizeImage(
      const AssetImage('assets/branding/app_icon.png'),
      width: 480,
    );
    await tester.pumpWidget(
      _testApp(
        SizedBox.expand(
          child: ArtworkBackdrop(image: bounded, base: Colors.black),
        ),
      ),
    );
    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).image, same(bounded));
    expect(tester.takeException(), isNull);
  });

  testWidgets('播放器开合时下层页面不经过透明或快照', (tester) async {
    const homeKey = ValueKey('transition-home');
    await tester.pumpWidget(
      _testApp(
        Builder(
          builder: (context) => Scaffold(
            key: homeKey,
            backgroundColor: Colors.red,
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  const PlayerTransitionPage<void>(
                    child: Scaffold(body: ColoredBox(color: Colors.blue)),
                  ).createRoute(context),
                ),
                child: const Text('打开播放器'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开播放器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final home = find.byKey(homeKey, skipOffstage: false);
    void expectLiveUnderlay() {
      final ancestors = find.ancestor(
        of: home,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SnapshotWidget ||
              widget is FadeTransition && widget.opacity.value != 1 ||
              widget is Opacity && widget.opacity != 1,
          skipOffstage: false,
        ),
      );
      expect(home, findsOneWidget);
      expect(ancestors, findsNothing);
    }

    expectLiveUnderlay();
    await tester.pumpAndSettle();
    expect(find.byKey(homeKey), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expectLiveUnderlay();
    await tester.pumpAndSettle();
    expect(find.byKey(homeKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('透明底栏后的动态尾部留白允许内容完整滑出', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const contentKey = ValueKey('last-scroll-content');

    await tester.pumpWidget(
      _testApp(
        Scaffold(
          extendBody: true,
          body: Builder(
            builder: (context) => CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 700)),
                const SliverToBoxAdapter(
                  child: SizedBox(key: contentKey, height: 50),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ),
              ],
            ),
          ),
          bottomNavigationBar: const SizedBox(height: 146),
        ),
      ),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(
      tester.getBottomRight(find.byKey(contentKey)).dy,
      lessThanOrEqualTo(500),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('底栏切页保留导航分支，只绘制当前分支并滑入', (tester) async {
    Widget branches(int index) => _testApp(
      AnimatedBranchContainer(
        currentIndex: index,
        children: const [
          ColoredBox(
            color: Colors.red,
            child: Center(child: Text('发现页')),
          ),
          ColoredBox(
            color: Colors.blue,
            child: Center(child: Text('搜索页')),
          ),
        ],
      ),
    );

    await tester.pumpWidget(branches(0));
    final search = find.text('搜索页', skipOffstage: false);
    final savedSearch = tester.element(search);
    final inactiveStart = tester.getCenter(search).dx;
    await tester.pumpWidget(branches(1));
    await tester.pump(const Duration(milliseconds: 100));
    final incomingMidpoint = tester.getCenter(find.text('搜索页')).dx;

    expect(find.text('发现页'), findsNothing);
    expect(find.text('发现页', skipOffstage: false), findsOneWidget);
    expect(find.text('搜索页'), findsOneWidget);
    expect(incomingMidpoint, lessThan(inactiveStart));
    await tester.pumpAndSettle();
    expect(tester.element(search), same(savedSearch));
    expect(tester.getCenter(search).dx, lessThan(incomingMidpoint));
    expect(tester.takeException(), isNull);
  });

  testWidgets('持久化分支失活时会释放其输入焦点', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    Widget branches(int index) => _testApp(
      AnimatedBranchContainer(
        currentIndex: index,
        children: [
          Material(child: TextField(focusNode: focusNode)),
          const ColoredBox(color: Colors.blue),
        ],
      ),
    );

    await tester.pumpWidget(branches(0));
    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.pumpWidget(branches(1));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('页面导航后返回不会恢复旧输入框焦点', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    late BuildContext navigationContext;
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [KeyboardDismissNavigatorObserver()],
        home: Builder(
          builder: (context) {
            navigationContext = context;
            return Scaffold(body: TextField(focusNode: focusNode));
          },
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    Navigator.of(
      navigationContext,
    ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    Navigator.of(navigationContext).pop();
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('歌单沉浸式头部在手机和大屏宽度下保持可读', (tester) async {
    for (final width in [360.0, 900.0]) {
      await tester.binding.setSurfaceSize(Size(width, 640));
      await tester.pumpWidget(
        _testApp(
          const Scaffold(
            body: SizedBox(
              height: 310,
              child: PlaylistHeader(
                title: '标题很长的测试歌单，用于验证窄屏排版不会发生溢出',
                subtitle: '测试创建者',
                description: '这是歌单简介，允许显示两行并在空间不足时正确省略。',
                artwork: null,
                cacheId: 'playlist:test',
                count: 999,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('歌曲行优先保留标题空间并维持触控高度', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 160));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _testApp(
        Scaffold(
          body: SongTile(
            song: song,
            variant: SongTileVariant.artwork,
            onTap: () {},
            trailing: const SizedBox.square(
              dimension: 40,
              child: Icon(Icons.more_vert_rounded),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(glass.GlassListTile)).height,
      greaterThanOrEqualTo(68),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('减少动画设置会关闭设计系统动效', (tester) async {
    Duration? resolved;
    await tester.pumpWidget(
      _testApp(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolved = KgMotion.resolve(context, KgMotion.slow);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(resolved, Duration.zero);
  });
}

void _noop() {}

Widget _testApp(Widget child) =>
    MaterialApp(theme: buildKgTheme(), home: child);

Future<Widget> _testShelfApp(Widget child) async {
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  return harness.app(rootWidget: _testApp(child));
}
