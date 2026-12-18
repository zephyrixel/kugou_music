import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/cache/audio_cache.dart';
import 'package:kgmusic/core/design_system/kg_choice_row.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_glass_backdrop.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';
import 'package:kgmusic/core/widgets/audio_quality_picker.dart';
import 'package:kgmusic/features/settings/settings_sections.dart';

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
    expect(find.byType(ClipRSuperellipse), findsOneWidget);
    final standardRow = find.widgetWithText(
      KgChoiceRow,
      AudioQuality.standard.label,
    );
    final standard = tester.widget<KgChoiceRow>(standardRow);
    final high = tester.widget<KgChoiceRow>(
      find.widgetWithText(KgChoiceRow, AudioQuality.high.label),
    );
    expect(standard.selected, isTrue);
    final selectionInk = tester.widget<Ink>(
      find.ancestor(of: standardRow, matching: find.byType(Ink)).first,
    );
    final fill = selectionInk.decoration! as ShapeDecoration;
    expect(fill.color, isNot(Colors.transparent));
    expect(fill.shape, isA<RoundedSuperellipseBorder>());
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
      final picker = find.byType(ClipRSuperellipse);
      expect(tester.getSize(picker).width, lessThan(320));
      final sheet = tester.widget<KgGlass>(find.byType(KgGlass));
      expect(sheet.radius, closeTo(40.5, 0.001));
      expect(find.byType(KgGlassBackdrop), findsNothing);
      expect(
        find.widgetWithText(KgChoiceRow, AudioQuality.standard.label),
        findsOneWidget,
      );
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

  testWidgets('cache slider previews changes and commits only on release', (
    tester,
  ) async {
    final changes = <double>[];
    final commits = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKgTheme(),
        home: Scaffold(
          body: StorageSettingsPanel(
            usage: const AudioCacheUsage(
              totalBytes: 128 * AudioCacheLimits.mebibyte,
              maxBytes: AudioCacheLimits.defaultBytes,
            ),
            loadingUsage: false,
            limitBytes: AudioCacheLimits.defaultBytes,
            busy: false,
            onChanged: changes.add,
            onChangeEnd: commits.add,
          ),
        ),
      ),
    );

    await tester.drag(find.byType(Slider), const Offset(120, 0));
    await tester.pump();

    expect(changes, isNotEmpty);
    expect(commits, hasLength(1));
    expect(find.textContaining('已使用 128.0 MB'), findsOneWidget);
  });
}
