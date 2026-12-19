import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/widgets/app_notice.dart';
import 'package:kgmusic/features/home/home_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  for (final reduceMotion in [false, true]) {
    testWidgets(
      'one notice; errors take priority (reduce motion: $reduceMotion)',
      (tester) async {
        final app = await UiAppHarness.create();
        addTearDown(app.dispose);
        await tester.pumpWidget(app.app(reduceMotion: reduceMotion));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold).last);
        showAppMessage(context, '准备下载');
        showAppMessage(context, '准备下载');
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('准备下载').hitTestable(), findsOneWidget);
        showAppError(context, '无法取得下载文件');
        showAppError(context, '无法取得下载文件');
        showAppMessage(context, '不要积压的成功');
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('准备下载'), findsNothing);
        expect(find.text('不要积压的成功'), findsNothing);
        final failed = find.text('无法取得下载文件');
        expect(failed.hitTestable(), findsOneWidget);
        expect(
          tester.widget<glass.GlassToast>(find.byType(glass.GlassToast)).type,
          glass.GlassToastType.error,
        );

        // Both timeout and explicit close clear the slot, including at zero
        // transition duration; a late closed event cannot clear a replacement.
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(failed, findsNothing);
        showAppError(context, '另一个失败');
        await tester.pump();
        await tester.pumpAndSettle();
        final close = MaterialLocalizations.of(context).closeButtonTooltip;
        await tester.tap(find.text(close));
        await tester.pumpAndSettle();
        showAppMessage(context, '新的结果');
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('新的结果').hitTestable(), findsOneWidget);
        expect(find.text('另一个失败'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'mounted but inactive shell branch does not display a late error',
    (tester) async {
      final app = await UiAppHarness.create();
      addTearDown(app.dispose);
      await tester.pumpWidget(app.app());
      await tester.pumpAndSettle();
      final source = tester.element(find.byType(HomeScreen));
      app.router.go('/search');
      await tester.pumpAndSettle();
      expect(source.mounted, isTrue);
      expect(TickerMode.valuesOf(source).enabled, isFalse);
      showAppError(source, '后台标签页的迟到错误');
      await tester.pumpAndSettle();
      expect(find.text('后台标签页的迟到错误'), findsNothing);
    },
  );

  testWidgets(
    'navigation expires the old notice without dismissing a new one',
    (tester) async {
      late BuildContext source;
      late BuildContext target;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                source = context;
                return TextButton(
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          body: Builder(
                            builder: (context) {
                              target = context;
                              return const Text('下一页');
                            },
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('打开'),
                );
              },
            ),
          ),
        ),
      );
      showAppMessage(source, '上一页完成');
      await tester.pump();
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      final messenger = ScaffoldMessenger.of(target);
      // Mirroring the production router listener, invalidate only the old item.
      expireAppNoticeBeforeNextFrame(messenger);
      showAppError(source, '上页的过期回调');
      showAppError(target, '当前页面错误');
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('上一页完成'), findsNothing);
      expect(find.text('上页的过期回调'), findsNothing);
      expect(find.text('当前页面错误').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
