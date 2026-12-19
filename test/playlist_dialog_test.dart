import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/app_dialogs.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets(
    'blank names stay open, keyboard submission returns trimmed input',
    (tester) async {
      ({String name, bool private})? result;
      await tester.pumpWidget(
        _launcher((context) async {
          result = await promptPlaylistName(context, title: '新建歌单');
        }),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(GlassTextField), '   ');
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(find.text('请输入歌单名称'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('playlist-editor-sheet')),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(result, isNull);

      await tester.enterText(find.byType(GlassTextField), '  晚风  ');
      final toggle = find.byType(GlassSwitch);
      expect(find.byType(GlassModalSheetScaffold), findsOneWidget);
      await tester.tap(toggle);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(result, (name: '晚风', private: true));
      expect(find.byKey(const ValueKey('playlist-editor-sheet')), findsNothing);
      expect(tester.takeException(), isNull);

      // Returning from the modal includes the full reverse animation; reopening
      // must not reuse a disposed controller or retain the previous validation.
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('请输入歌单名称'), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'destructive confirmation focuses cancel and returns one result',
    (tester) async {
      bool? result;
      await tester.pumpWidget(
        _launcher((context) async {
          result = await confirmDialog(
            context,
            title: '删除歌单？',
            content: '仍可在资料库里播放歌曲。',
            confirmLabel: '删除',
            destructive: true,
          );
        }),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'editing keeps metadata and remains usable above a large keyboard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(tester.view.resetViewInsets);
      ({String name, String intro, String tags, bool private})? result;
      await tester.pumpWidget(
        _launcher((context) async {
          result = await promptPlaylistEdit(
            context,
            name: '夜晚',
            intro: '沿途的风景',
            tags: '轻音乐,夜晚',
            private: true,
          );
        }, textScale: 2),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(
        bottom: 200 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      final save = find.text('保存');
      expect(tester.getBottomRight(save).dy, lessThanOrEqualTo(368));
      expect(
        tester.getBottomRight(find.byType(GlassTextField).first).dy,
        lessThanOrEqualTo(368),
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(GlassTextField).first, '   ');
      await tester.ensureVisible(find.text('保存'));
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请输入歌单名称'), findsOneWidget);
      expect(result, isNull);
      await tester.ensureVisible(find.byType(GlassTextField).first);
      await tester.enterText(find.byType(GlassTextField).first, '  晚风  ');
      await tester.ensureVisible(find.text('保存'));
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(result, (
        name: '晚风',
        intro: '沿途的风景',
        tags: '轻音乐,夜晚',
        private: true,
      ));
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _launcher(
  Future<void> Function(BuildContext) open, {
  double textScale = 1,
}) => MaterialApp(
  theme: buildKgTheme(),
  builder: (context, child) => GlassTheme(
    data: const GlassThemeData.ios27(),
    child: MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) =>
          TextButton(onPressed: () => open(context), child: const Text('打开')),
    ),
  ),
);
