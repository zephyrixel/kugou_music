import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_refresh.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

void main() {
  testWidgets('working and cancelled pull gestures keep a light refresh cue', (
    tester,
  ) async {
    final done = Completer<void>();
    var refreshCount = 0;
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: KgRefresh(
              onRefresh: () {
                refreshCount++;
                return done.future;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [SizedBox(height: 1200, child: Text('歌曲'))],
              ),
            ),
          ),
        ),
      ),
    );
    final scroll = find.byType(ListView);
    final spinner = find.byType(CupertinoActivityIndicator);
    expect(spinner, findsNothing);

    final forward = await tester.startGesture(tester.getCenter(scroll));
    await forward.moveBy(const Offset(0, -80));
    await tester.pump();
    expect(spinner, findsNothing);
    await forward.up();
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    await tester.pumpAndSettle();

    await tester.drag(scroll, const Offset(0, 32));
    await tester.pumpAndSettle();
    expect(spinner, findsNothing);
    expect(refreshCount, 0);

    final pull = await tester.startGesture(tester.getCenter(scroll));
    await pull.moveBy(const Offset(0, 75));
    await tester.pump();
    expect(spinner, findsOneWidget);
    expect(tester.widget<CupertinoActivityIndicator>(spinner).animating, false);
    expect(refreshCount, 0);

    await pull.moveBy(const Offset(0, 145));
    await pull.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump();
    expect(refreshCount, 1);
    expect(spinner, findsOneWidget);
    expect(tester.widget<CupertinoActivityIndicator>(spinner).animating, false);
    expect(find.bySemanticsLabel('正在刷新'), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    done.complete();
    await tester.pumpAndSettle();
    expect(spinner, findsNothing);
    semantics.dispose();
  });

  testWidgets('busy cue uses Cupertino ticks and honors reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: KgBusyIndicator())),
    );
    final busy = find.byType(CupertinoActivityIndicator);
    expect(tester.widget<CupertinoActivityIndicator>(busy).animating, true);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Center(child: KgBusyIndicator()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<CupertinoActivityIndicator>(busy).animating, false);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('status content stays reachable in a short viewport', (
    tester,
  ) async {
    var retries = 0;
    await tester.binding.setSurfaceSize(const Size(320, 120));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: const Scaffold(body: KgEmptyView('输入歌曲或歌手名称')),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: KgErrorView(
            message: '连接失败',
            onRetry: () async {
              retries++;
            },
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('重试'));
    await tester.tap(find.text('重试'));
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('错误和普通提示使用与背景匹配的文字颜色', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    showAppError(context, '网络连接失败');
    await tester.pump();

    var toast = tester.widget<glass.GlassToast>(find.byType(glass.GlassToast));
    expect(toast.type, glass.GlassToastType.error);
    expect(
      tester
          .getSemantics(find.byType(glass.GlassToast))
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );
    var text = tester.widget<Text>(find.text('网络连接失败'));
    expect(
      _contrast(text.style!.color!, KgColors.light.background),
      greaterThanOrEqualTo(4.5),
    );

    clearAppNotice(ScaffoldMessenger.of(context));
    await tester.pumpAndSettle();
    showAppMessage(context, '已添加到歌单');
    await tester.pump();

    toast = tester.widget<glass.GlassToast>(find.byType(glass.GlassToast));
    expect(toast.type, glass.GlassToastType.neutral);
    text = tester.widget<Text>(find.text('已添加到歌单'));
    expect(
      _contrast(text.style!.color!, KgColors.light.background),
      greaterThanOrEqualTo(4.5),
    );
  });
}

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
}
