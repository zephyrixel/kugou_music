import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_brand_mark.dart';
import 'package:kgmusic/core/widgets/kg_form_group.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';
import 'package:kgmusic/features/auth/launch_placeholder.dart';
import 'package:kgmusic/features/auth/login_screen.dart';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

void main() {
  final request = find.byKey(const ValueKey('request-sms-code'));
  final submit = find.byKey(const ValueKey('submit-sms-login'));
  final phone = find.byType(CupertinoTextField).at(0);
  final code = find.byType(CupertinoTextField).at(1);

  testWidgets('cold boot, validation, resend, autofill and keyboard login', (
    tester,
  ) async {
    final auth = _AuthFlow()..status = AuthStatus.booting;
    final harness = await UiAppHarness.create(auth: auth);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    expect(find.byType(LaunchPlaceholder), findsOneWidget);
    expect(find.byType(KgBrandMark), findsOneWidget);

    auth.setStatus(AuthStatus.guest);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(KgFormGroup), findsOneWidget);
    expect(find.byType(glass.GlassFormField), findsNWidgets(2));

    await tester.enterText(phone, '13800138000');
    await tester.longPress(phone);
    await tester.pumpAndSettle();
    expect(find.byType(glass.GlassEditMenu), findsOneWidget);
    await tester.enterText(phone, '');
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoTextField>(phone).autofillHints, [
      AutofillHints.telephoneNumberNational,
    ]);
    expect(tester.widget<CupertinoTextField>(code).autofillHints, [
      AutofillHints.oneTimeCode,
    ]);

    await tester.tap(request);
    await tester.pump();
    expect(find.textContaining('请输入 7–20 位手机号'), findsOneWidget);
    expect(auth.requestedNumber, isNull);

    await tester.enterText(phone, '+8613800138000');
    await tester.tap(request);
    await tester.pump();
    expect(auth.requestedNumber, '+8613800138000');
    expect(find.text('正在发送'), findsOneWidget);
    expect(tester.widget<KgGlassAction>(request).onPressed, isNull);

    auth.completeSms();
    await tester.pumpAndSettle();
    expect(find.text('60 秒后可重发'), findsOneWidget);
    expect(tester.widget<CupertinoTextField>(code).focusNode!.hasFocus, isTrue);
    expect(tester.widget<KgGlassAction>(request).onPressed, isNull);

    await tester.enterText(code, 'ab12');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('请输入 4–8 位数字验证码'), findsOneWidget);
    expect(auth.credentials, isNull);

    await tester.enterText(code, '012345');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(auth.credentials, ('+8613800138000', '012345'));
    expect(find.text('正在登录'), findsOneWidget);
    expect(tester.widget<KgGlassAction>(submit).onPressed, isNull);

    auth.completeLogin(success: false);
    await tester.pumpAndSettle();
    expect(find.text('验证码错误，请重试。'), findsOneWidget);
    expect(tester.widget<KgGlassAction>(submit).onPressed, isNotNull);

    await tester.tap(submit);
    await tester.pump();
    auth.completeLogin(success: true);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byTooltip('账号与会员'), findsOneWidget);
  });

  testWidgets('account logout confirms and returns to the redesigned form', (
    tester,
  ) async {
    final auth = _AuthFlow();
    final harness = await UiAppHarness.create(auth: auth);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('账号与会员'));
    await tester.pumpAndSettle();
    final logout = find.text('退出登录');
    await tester.ensureVisible(logout);
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.text('退出登录？'), findsOneWidget);
    await tester.tap(find.text('退出'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(KgFormGroup), findsOneWidget);
  });

  testWidgets('expired account notice fits at 320dp with large type and IME', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = _AuthFlow()
      ..status = AuthStatus.expired
      ..message = '本机登录信息已失效，请重新登录。';
    final harness = await UiAppHarness.create(auth: auth);
    addTearDown(harness.dispose);
    await tester.pumpWidget(
      harness.app(
        textScale: 2.0,
        theme: buildKgTheme(brightness: Brightness.dark),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.enterText(phone, '13800138000');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoTextField>(code).focusNode!.hasFocus, isTrue);

    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      submit,
      120,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _AuthFlow extends UiAuthController {
  String? requestedNumber;
  (String, String)? credentials;
  late Completer<void> _sms;
  late Completer<bool> _login;

  @override
  bool get busy =>
      status == AuthStatus.sendingCode || status == AuthStatus.signingIn;

  void setStatus(AuthStatus value) {
    status = value;
    notifyListeners();
  }

  @override
  Future<void> sendCode(String mobile) {
    requestedNumber = mobile;
    _sms = Completer<void>();
    setStatus(AuthStatus.sendingCode);
    return _sms.future;
  }

  void completeSms() {
    resendSeconds = 60;
    setStatus(AuthStatus.codeSent);
    _sms.complete();
  }

  @override
  Future<bool> login(String mobile, String code) {
    credentials = (mobile, code);
    message = null;
    _login = Completer<bool>();
    setStatus(AuthStatus.signingIn);
    return _login.future;
  }

  void completeLogin({required bool success}) {
    if (!success) message = '验证码错误，请重试。';
    setStatus(success ? AuthStatus.authenticated : AuthStatus.failure);
    _login.complete(success);
  }

  @override
  Future<void> logout() async => setStatus(AuthStatus.guest);
}
