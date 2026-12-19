import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/design_system/kg_choice_row.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';
import 'package:kgmusic/core/widgets/kg_settings_group.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

import 'support/ui_app_harness.dart';

void main() {
  testWidgets('quality picker exposes every supported playback quality', (
    tester,
  ) async {
    AudioQuality? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selected = await showQualityPicker(
                  context,
                  selected: AudioQuality.standard,
                );
              },
              child: const Text('选择音质'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('选择音质'));
    await tester.pumpAndSettle();
    expect(find.byType(glass.GlassModalSheetScaffold), findsOneWidget);
    final standardRow = find.widgetWithText(
      KgChoiceRow,
      AudioQuality.standard.label,
    );
    final standard = tester.widget<KgChoiceRow>(standardRow);
    final high = tester.widget<KgChoiceRow>(
      find.widgetWithText(KgChoiceRow, AudioQuality.high.label),
    );
    expect(standard.selected, isTrue);
    final selectedButton = tester.widget<glass.GlassButton>(
      find.ancestor(of: standardRow, matching: find.byType(glass.GlassButton)),
    );
    expect(selectedButton.isSelected, isTrue);
    expect(selectedButton.surfaceStyle, glass.GlassSurfaceStyle.solid);
    expect(selectedButton.color, isNot(anyOf(isNull, Colors.transparent)));
    expect(high.selected, isFalse);
    expect(find.text(AudioQuality.standard.label), findsOneWidget);
    expect(find.text(AudioQuality.high.label), findsOneWidget);
    expect(find.text(AudioQuality.flac.label), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(AudioQuality.superQuality.label),
      120,
      scrollable: find.byType(Scrollable).last,
    );

    await tester.pumpAndSettle();
    final lastQuality = find.text(AudioQuality.superQuality.label);
    expect(lastQuality.hitTestable(), findsOneWidget);
    await tester.tap(lastQuality);
    await tester.pumpAndSettle();
    expect(selected, AudioQuality.superQuality);
  });

  testWidgets(
    'continuous quality picker stays scrollable at 320dp and 2x text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      AudioQuality? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKgTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
              highContrast: true,
            ),
            child: KgGlassSettings(solid: true, child: child!),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showQualityPicker(
                    context,
                    selected: AudioQuality.standard,
                  );
                },
                child: const Text('音质'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('音质'));
      await tester.pumpAndSettle();
      expect(find.byType(glass.GlassModalSheetScaffold), findsOneWidget);
      final choice = find.widgetWithText(
        KgChoiceRow,
        AudioQuality.standard.label,
      );
      expect(choice, findsOneWidget);
      final bounds = tester.getRect(choice);
      expect(bounds.left, greaterThan(0));
      expect(bounds.right, lessThan(320));
      final cancel = find.text('取消').hitTestable();
      expect(cancel, findsOneWidget);
      expect(tester.getSize(cancel).height, greaterThan(0));
      final last = find.text(AudioQuality.superQuality.label);
      await tester.scrollUntilVisible(
        last,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(cancel, findsOneWidget);
      await tester.tap(last.hitTestable());
      await tester.pumpAndSettle();
      expect(result, AudioQuality.superQuality);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('quality sheet returns keyboard focus after escape and choose', (
    tester,
  ) async {
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    AudioQuality? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              focusNode: trigger,
              autofocus: true,
              onPressed: () async {
                result = await showQualityPicker(
                  context,
                  selected: AudioQuality.high,
                );
              },
              child: const Text('质量'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(KgChoiceRow), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(trigger.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final high = find.widgetWithText(KgChoiceRow, '高品');
    expect(Focus.of(tester.element(high)).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(result, AudioQuality.flac);
    expect(trigger.hasPrimaryFocus, isTrue);
  });

  testWidgets('cache limit shows drag preview and saves only on release', (
    tester,
  ) async {
    final harness = await UiAppHarness.create();
    addTearDown(harness.dispose);
    final cache = _SettingsCache();
    await tester.pumpWidget(
      harness.app(
        builder: (context, child) => ProviderScope(
          overrides: [audioCacheProvider.overrideWithValue(cache)],
          child: child,
        ),
      ),
    );
    harness.router.go('/account/settings');
    await tester.pumpAndSettle();
    final slider = find.byType(glass.GlassSlider);
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();
    try {
      final control = find.bySemanticsLabel('歌曲缓存上限');
      String currentDisplay() =>
          tester.getSemantics(control).getSemanticsData().value;
      final initialDisplay = currentDisplay();
      final initialLimit = harness.settings.settings.audioCacheMaxBytes;

      Future<TestGesture> changeByDrag() async {
        final gesture = await tester.startGesture(tester.getCenter(slider));
        await gesture.moveBy(const Offset(20, 0));
        await gesture.moveBy(const Offset(100, 0));
        await tester.pump();
        return gesture;
      }

      final cancelled = await changeByDrag();
      expect(currentDisplay(), isNot(initialDisplay));
      expect(harness.settings.settings.audioCacheMaxBytes, initialLimit);
      expect(cache.writes, isEmpty);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(currentDisplay(), initialDisplay);
      expect(harness.settings.settings.audioCacheMaxBytes, initialLimit);
      expect(cache.writes, isEmpty);

      final committed = await changeByDrag();
      expect(harness.settings.settings.audioCacheMaxBytes, initialLimit);
      await committed.up();
      await tester.pumpAndSettle();
      final updated = harness.settings.settings.audioCacheMaxBytes;
      expect(updated, greaterThan(initialLimit));
      expect(cache.writes, [updated]);
      expect(find.textContaining('已使用 128.0 MB'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('settings row and its glass switch each toggle once', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => KgToggleRow(
              title: '减弱透明度',
              value: changes.lastOrNull ?? false,
              onChanged: (value) => setState(() => changes.add(value)),
            ),
          ),
        ),
      ),
    );

    final toggle = find.byType(glass.GlassSwitch);
    await tester.tap(toggle);
    await tester.pump();
    expect(changes, [true]);

    await tester.tap(find.text('减弱透明度'));
    await tester.pump();
    expect(changes, [true, false]);
    expect(tester.widget<glass.GlassSwitch>(toggle).value, isFalse);
  });
}

class _SettingsCache extends Fake implements AudioCacheManager {
  final writes = <int>[];

  @override
  Future<void> setMaxBytes(int bytes) async {
    writes.add(bytes);
  }

  @override
  Future<AudioCacheUsage> usage() async => AudioCacheUsage(
    totalBytes: 128 * AudioCacheLimits.mebibyte,
    maxBytes: writes.lastOrNull ?? AudioCacheLimits.defaultBytes,
  );
}
