import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/bootstrap_failure.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

void main() {
  testWidgets('startup diagnostic remains readable in a short dark window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 225);
    tester.view.devicePixelRatio = 1;
    final platform = tester.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    platform.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(platform.clearPlatformBrightnessTestValue);
    addTearDown(platform.clearTextScaleFactorTestValue);
    const failure = BootstrapFailure(BootstrapFailureKind.secureStorage);
    await tester.pumpWidget(const BootstrapFailureApp(failure: failure));
    expect(find.text(failure.title), findsOneWidget);
    final message = find.text(failure.message);
    expect(Theme.of(tester.element(message)).brightness, Brightness.dark);
    expect(KgColors.of(tester.element(message)).background, Colors.black);
    await tester.ensureVisible(message);
    expect(tester.takeException(), isNull);
  });
}
