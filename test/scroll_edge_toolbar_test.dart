import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/account/account_screen.dart';
import 'package:kgmusic/features/home/discover_screen.dart';
import 'package:kgmusic/features/home/home_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets(
    'dock animation updates home footer without rebuilding HomeScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(reduceMotion: false));
      await tester.pumpAndSettle();
      final mainScroll = find.byKey(const PageStorageKey('discover-scroll'));
      final scrollable = find
          .descendant(of: mainScroll, matching: find.byType(Scrollable))
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final home = tester.element(find.byType(HomeScreen));
      PlaybackInsets insets() =>
          home.getInheritedWidgetOfExactType<PlaybackInsets>()!;
      final initialBottom = insets().bottom;
      expect(initialBottom, greaterThan(0));
      final originalListener = debugOnRebuildDirtyWidget;
      addTearDown(() => debugOnRebuildDirtyWidget = originalListener);
      final footer = find.byKey(
        const ValueKey('home-playback-padding'),
        skipOffstage: false,
      );
      final initialPadding = tester.widget<SizedBox>(footer).height!;
      var builds = 0;
      final changedInsets = <double>{};
      debugOnRebuildDirtyWidget = (element, built) {
        originalListener?.call(element, built);
        if (identical(element, home)) builds++;
      };
      insets().onMinimizeNavigation!(true);
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        changedInsets.add(insets().bottom);
      }
      expect(changedInsets.length, greaterThan(5));
      expect(insets().bottom, lessThan(initialBottom));
      expect(tester.widget<SizedBox>(footer).height, lessThan(initialPadding));
      expect(
        builds,
        0,
        reason: 'home rebuilds across ${changedInsets.length} distinct insets',
      );
    },
  );

  for (final (location, title, scrollKey, size, isDark) in [
    ('/', '首页', 'discover-scroll', const Size(390, 780), false),
    ('/discover', '发现', 'discovery-catalog', const Size(320, 700), true),
  ]) {
    testWidgets('$title scroll edge follows content and keeps one heading', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      if (isDark) await app.settings.setReduceTransparency(true);
      await tester.pumpWidget(
        app.app(
          textScale: isDark ? 2 : 1,
          reduceMotion: isDark,
          theme: buildKgTheme(
            brightness: isDark ? Brightness.dark : Brightness.light,
          ),
        ),
      );
      app.router.go(location);
      await tester.pumpAndSettle();
      final edge = find.descendant(
        of: find.byType(location == '/' ? HomeScreen : DiscoverScreen),
        matching: find.byType(KgScrollEdge),
      );
      final headline = find.descendant(of: edge, matching: find.text(title));
      final account = find.descendant(
        of: edge,
        matching: find.byTooltip('账号与会员'),
      );
      final mainScroll = find.byKey(PageStorageKey(scrollKey));
      final scrollable = find
          .descendant(of: mainScroll, matching: find.byType(Scrollable))
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;

      expect(tester.widget<KgScrollEdge>(edge).progress, 0);
      expect(tester.widget<Text>(headline).style!.fontSize, 34);
      expect(tester.getSemantics(headline).flagsCollection.isHeader, isTrue);
      final ownTitle = tester.element(headline);
      final expanded = tester.getSize(edge).height;
      expect(account.hitTestable(), findsOneWidget);

      position.jumpTo(14);
      await tester.pump();
      expect(tester.getSize(edge).height, lessThan(expanded));
      expect(
        tester.widget<KgScrollEdge>(edge).progress,
        inExclusiveRange(0, 1),
      );
      if (!isDark) {
        expect(
          tester.widget<Text>(headline).style!.fontSize,
          inExclusiveRange(22, 34),
        );
      }
      position.jumpTo(260);
      await tester.pump();
      expect(tester.widget<Text>(headline).style!.fontSize, 22);
      expect(tester.widget<KgScrollEdge>(edge).progress, 1);
      expect(tester.element(headline), same(ownTitle));
      expect(account.hitTestable(), findsOneWidget);
      expect(tester.getSemantics(headline).flagsCollection.isHeader, isTrue);
      expect(tester.getBottomLeft(edge).dy, lessThan(size.height / 3));

      position.jumpTo(0);
      await tester.pump();
      expect(tester.getSize(edge).height, expanded);
      expect(tester.widget<Text>(headline).style!.fontSize, 34);
      expect(tester.takeException(), isNull);
      await tester.tap(account);
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
    });
  }
}
