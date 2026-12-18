import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/core/widgets/kg_text_editing.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_animated_size.dart';
import 'package:kgmusic/core/widgets/kg_brand_mark.dart';
import 'package:kgmusic/core/widgets/kg_form_group.dart';
import 'package:kgmusic/core/widgets/kg_layout.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/auth/auth_input.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobile = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  String? _mobileError;
  String? _codeError;

  @override
  void dispose() {
    _mobile.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final auth = ref.read(authControllerProvider);
    if (auth.busy || auth.resendSeconds > 0) return;
    final number = _mobile.text.trim();
    final error = validateMobile(number);
    setState(() => _mobileError = error);
    if (error != null) return;
    FocusScope.of(context).unfocus();
    await auth.sendCode(number);
    if (mounted &&
        auth.status == AuthStatus.codeSent &&
        _mobile.text.trim() == number) {
      _codeFocus.requestFocus();
    }
  }

  Future<void> _submitLogin() async {
    final auth = ref.read(authControllerProvider);
    if (auth.busy) return;
    final mobileError = validateMobile(_mobile.text);
    final codeError = validateSmsCode(_code.text);
    setState(() {
      _mobileError = mobileError;
      _codeError = codeError;
    });
    if (mobileError != null || codeError != null) return;
    FocusScope.of(context).unfocus();
    await auth.login(_mobile.text.trim(), _code.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final colors = KgColors.of(context);
    final sending = auth.status == AuthStatus.sendingCode;
    final signingIn = auth.status == AuthStatus.signingIn;
    final error = auth.status == AuthStatus.failure;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kgSystemUiOverlayFor(Theme.of(context).brightness),
      child: Scaffold(
        body: SafeArea(
          child: KgContentWidth(
            maxWidth: 440,
            child: AutofillGroup(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  24,
                  keyboardOpen ? 24 : 52,
                  24,
                  32,
                ),
                children: [
                  const Center(child: KgBrandMark(size: 68)),
                  const SizedBox(height: KgSpacing.lg),
                  Semantics(
                    header: true,
                    child: Text(
                      '登录 KGMusic',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: KgSpacing.xs),
                  Text(
                    '使用酷狗账号的手机号登录',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
                  ),
                  const SizedBox(height: KgSpacing.xxl),
                  KgFormGroup(
                    children: [
                      TextField(
                        contextMenuBuilder: kgTextSelectionToolbar,
                        selectionControls: kgTextSelectionControls,
                        controller: _mobile,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [
                          AutofillHints.telephoneNumberNational,
                        ],
                        textInputAction: TextInputAction.next,
                        onEditingComplete: _codeFocus.requestFocus,
                        onChanged: (_) {
                          if (_mobileError != null) {
                            setState(() => _mobileError = null);
                          }
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                        ],
                        decoration: kgFormInput(
                          context,
                          label: '手机号',
                          hint: '含区号时以 + 开头',
                          error: _mobileError,
                        ),
                      ),
                      TextField(
                        contextMenuBuilder: kgTextSelectionToolbar,
                        selectionControls: kgTextSelectionControls,
                        controller: _code,
                        focusNode: _codeFocus,
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submitLogin(),
                        onChanged: (_) {
                          if (_codeError != null) {
                            setState(() => _codeError = null);
                          }
                        },
                        maxLength: 8,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: kgFormInput(
                          context,
                          label: '验证码',
                          hint: '4–8 位数字',
                          error: _codeError,
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      key: const ValueKey('request-sms-code'),
                      onPressed: auth.busy || auth.resendSeconds > 0
                          ? null
                          : _requestCode,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.accentSecondary,
                        shape: const StadiumBorder(),
                      ),
                      child: _WorkingLabel(
                        message: sending
                            ? '正在发送'
                            : auth.resendSeconds > 0
                            ? '${auth.resendSeconds} 秒后可重发'
                            : '获取验证码',
                        working: sending,
                      ),
                    ),
                  ),
                  KgAnimatedSize(
                    duration: KgMotion.resolve(context, KgMotion.fast),
                    child: auth.message == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(
                              top: KgSpacing.xs,
                              bottom: KgSpacing.sm,
                            ),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                auth.message!,
                                style: TextStyle(
                                  color: error
                                      ? colors.error
                                      : colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: KgSpacing.sm),
                  FilledButton(
                    key: const ValueKey('submit-sms-login'),
                    onPressed: auth.busy ? null : _submitLogin,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                      disabledForegroundColor: signingIn
                          ? colors.textMuted
                          : colors.disabled,
                      textStyle: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontSize: 17),
                    ),
                    child: _WorkingLabel(
                      message: signingIn ? '正在登录' : '登录',
                      working: signingIn,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkingLabel extends StatelessWidget {
  const _WorkingLabel({required this.message, required this.working});

  final String message;
  final bool working;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (working) ...[
        ExcludeSemantics(
          child: KgBusyIndicator(
            size: 18,
            color: DefaultTextStyle.of(context).style.color,
          ),
        ),
        const SizedBox(width: KgSpacing.xs),
      ],
      Flexible(child: Text(message, textAlign: TextAlign.center)),
    ],
  );
}
