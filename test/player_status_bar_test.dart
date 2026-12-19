import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:kgmusic/features/player/player_status_bar.dart';

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('top bar follows only the current Android landscape player', (
    tester,
  ) async {
    final requests = _trackRequests(tester, TargetPlatform.android);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    await tester.pumpWidget(app.app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(requests, [true]);
    expect(tester.takeException(), isNull, reason: 'Entering landscape');

    // The user's transient reveal changes safe padding, not the request.
    tester.view.padding = const FakeViewPadding(top: 24);
    await tester.pumpAndSettle();
    tester.view.padding = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(requests, [true]);
    expect(tester.takeException(), isNull, reason: 'Transient top bar reveal');

    final context = tester.element(find.byType(PlayerScreen));
    final overlay = showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('Overlay')),
    );
    await tester.pumpAndSettle();
    expect(requests, [true, false]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await overlay;
    expect(requests, [true, false, true]);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(requests.last, isFalse);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(requests.last, isTrue);

    await tester.tap(find.byTooltip('收起播放器'));
    await tester.pumpAndSettle();
    expect(app.router.routerDelegate.state.uri.path, '/');
    expect(requests.last, isFalse);
    expect(requests, [true, false, true, false, true, false]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the current landscape scope yields to the IME', (tester) async {
    final requests = _trackRequests(tester, TargetPlatform.android);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpWidget(
      const MaterialApp(home: PlayerStatusBar(child: SizedBox.expand())),
    );
    await tester.pumpAndSettle();
    expect(requests, [true]);

    tester.view.viewInsets = const FakeViewPadding(bottom: 130);
    await tester.pumpAndSettle();
    expect(requests, [true, false]);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(requests, [true, false, true]);
  });

  testWidgets('desktop has no native status bar request', (tester) async {
    final requests = _trackRequests(tester, TargetPlatform.windows);
    tester.view.physicalSize = const Size(960, 580);
    final app = await UiAppHarness.create();
    addTearDown(app.dispose);
    await tester.pumpWidget(app.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    expect(app.router.routerDelegate.state.uri.path, '/player');
    expect(requests, isEmpty);
  });
}

List<bool> _trackRequests(WidgetTester tester, TargetPlatform platform) {
  debugDefaultTargetPlatformOverride = platform;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  const channel = MethodChannel('kgmusic/player_status_bar');
  final messenger = tester.binding.defaultBinaryMessenger;
  final requests = <bool>[];
  messenger.setMockMethodCallHandler(channel, (call) async {
    expect(call.method, 'setHidden');
    final args = call.arguments as List<Object?>;
    expect(args.first, isA<int>());
    requests.add(args.last! as bool);
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
    tester.view.reset();
  });
  return requests;
}
