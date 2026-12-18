import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/notification_navigation_controller.dart';

void main() {
  testWidgets('通知连续点击或已在播放器时不会重复压入播放器路由', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('首页')),
        ),
        GoRoute(
          path: '/player',
          builder: (_, _) => const Scaffold(body: Text('播放器')),
        ),
      ],
    );
    addTearDown(router.dispose);

    var mounted = true;
    final controller = NotificationNavigationController(
      router: router,
      hasMediaItem: () => true,
      isMounted: () => mounted,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    controller
      ..openNotificationTarget()
      ..openNotificationTarget();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('播放器'), findsOneWidget);
    expect(router.routerDelegate.state.matchedLocation, '/player');
    // push 路由不会写入 RouteMatchList.uri；旧实现因此始终误判为首页。
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(router.routerDelegate.currentConfiguration.matches, hasLength(2));

    controller.openNotificationTarget();
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.matches, hasLength(2));

    mounted = false;
  });

  testWidgets('home notification coalesces while redirect is unresolved', (
    tester,
  ) async {
    final redirect = Completer<String?>();
    var redirects = 0;
    final router = GoRouter(
      initialLocation: '/account',
      redirect: (_, state) async {
        if (state.uri.path != '/') return null;
        redirects++;
        return redirects == 1 ? redirect.future : null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('首页')),
        ),
        GoRoute(
          path: '/account',
          builder: (_, _) => const Scaffold(body: Text('账号')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final controller = NotificationNavigationController(
      router: router,
      hasMediaItem: () => false,
      isMounted: () => true,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('账号'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);

    controller.openNotificationTarget();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump();
    expect(redirects, 1);

    controller.openNotificationTarget();
    await tester.pumpAndSettle();
    expect(redirects, 1);
    redirect.complete('/account');
    await tester.pumpAndSettle();
    expect(find.text('账号'), findsOneWidget);

    controller.openNotificationTarget();
    await tester.pumpAndSettle();
    expect(redirects, 2);
    expect(find.text('首页'), findsOneWidget);
  });
}
