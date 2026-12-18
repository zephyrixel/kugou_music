import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/app.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/core/widgets/app_notice.dart';
import 'package:kgmusic/features/account/account_screen.dart';
import 'package:kgmusic/features/home/home_screen.dart';

import 'support/ui_app_harness.dart';

Future<({GoRouter router, AppErrorBus errors})> _start(
  WidgetTester tester,
) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final harness = await UiAppHarness.create();
  final errors = AppErrorBus();
  addTearDown(errors.dispose);
  addTearDown(harness.dispose);
  await tester.pumpWidget(
    harness.app(
      rootWidget: ProviderScope(
        overrides: [appErrorBusProvider.overrideWithValue(errors)],
        child: const KgMusicApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
  return (router: app.routerConfig! as GoRouter, errors: errors);
}

void main() {
  testWidgets(
    'actual app expires route hints on push and pop with unchanged URL',
    (tester) async {
      final (:router, errors: _) = await _start(tester);
      final url = router.routerDelegate.currentConfiguration.uri;
      final home = tester.element(find.byType(HomeScreen));
      showAppMessage(home, '首页完成');
      await tester.pumpAndSettle();
      expect(find.text('首页完成'), findsOneWidget);

      unawaited(
        showDialog<void>(
          context: home,
          builder: (_) => const Dialog(child: Text('临时弹层')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('首页完成'), findsOneWidget);
      Navigator.of(tester.element(find.text('临时弹层'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('首页完成'), findsOneWidget);

      await tester.tap(find.byTooltip('账号与会员'));
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri, url);
      expect(router.routerDelegate.state.matchedLocation, '/account');
      expect(find.text('首页完成'), findsNothing);

      final account = tester.element(find.byType(AccountScreen));
      showAppError(account, '账号页面提示');
      await tester.pumpAndSettle();
      expect(find.text('账号页面提示'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri, url);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('账号页面提示'), findsNothing);

      showAppMessage(tester.element(find.byType(HomeScreen)), '换分支前的提示');
      await tester.pumpAndSettle();
      router.go('/discover');
      await tester.pumpAndSettle();
      expect(find.text('换分支前的提示'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'a duplicate system error retains global ownership and priority',
    (tester) async {
      final (:router, :errors) = await _start(tester);
      final home = tester.element(find.byType(HomeScreen));
      showAppError(home, '系统播放失败');
      errors.add('系统播放失败');
      await tester.pumpAndSettle();
      expect(find.text('系统播放失败'), findsOneWidget);

      await tester.tap(find.byTooltip('账号与会员'));
      await tester.pumpAndSettle();
      expect(find.text('系统播放失败'), findsOneWidget);
      showAppMessage(tester.element(find.byType(AccountScreen)), '不能盖住全局错误');
      await tester.pumpAndSettle();
      expect(find.text('不能盖住全局错误'), findsNothing);
      expect(find.text('系统播放失败'), findsOneWidget);

      router.go('/discover');
      await tester.pumpAndSettle();
      expect(find.text('系统播放失败'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
