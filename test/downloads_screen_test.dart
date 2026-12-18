import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/design_system/kg_choice_row.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';
import 'package:kgmusic/features/player/mini_player.dart';

import 'support/ui_app_harness.dart';

class _DownloadUiPort extends Fake implements DownloadManager {
  @override
  final session = AccountSession()
    ..update(
      const AuthSnapshot(
        authenticated: true,
        fingerprintRegistered: true,
        userId: 1,
      ),
    );
  final _updates = StreamController<DownloadView>.broadcast();
  DownloadView fixture = (jobs: [], groups: []);
  AudioDownload? queued;
  final removed = <int>[];
  final scoped = <(int, int)>[];

  @override
  bool get networkAllowed => true;
  @override
  Stream<bool> get networkChanges => const Stream.empty();
  @override
  bool? backgroundAvailable;
  @override
  Stream<bool?> get backgroundChanges => const Stream.empty();

  @override
  Future<int> enqueue(
    String title,
    Iterable<Song> songs, {
    required AudioQuality quality,
    required bool allowLower,
  }) async {
    final song = songs.single;
    queued = _job(
      song,
      DownloadState.queued,
      quality: quality,
      allowLower: allowLower,
    );
    fixture = (jobs: [queued!], groups: []);
    _updates.add(fixture);
    return 1;
  }

  @override
  Stream<DownloadView> watch(int owner) async* {
    yield fixture;
    yield* _updates.stream;
  }

  @override
  Future<void> remove(int id) async => removed.add(id);

  @override
  Future<void> removeFromGroup(int group, int id) async =>
      scoped.add((group, id));

  Future<void> close() async {
    await session.dispose();
    await _updates.close();
  }
}

AudioDownload _job(
  Song song,
  DownloadState state, {
  AudioQuality quality = AudioQuality.standard,
  bool allowLower = false,
}) => AudioDownload(
  id: 1,
  owner: 1,
  songId: song.id,
  songData: jsonEncode(SongCodec.encode(song)),
  requestedQuality: quality.name,
  actualQuality: state == DownloadState.ready ? quality.name : null,
  allowLower: allowLower,
  resourceVersion: downloadVersion(song, quality, allowLower),
  state: state.name,
  receivedBytes: state == DownloadState.ready ? 4 * 1024 * 1024 : 0,
  totalBytes: state == DownloadState.ready ? 4 * 1024 * 1024 : null,
  priority: 0,
  createdAt: DateTime(2026),
);

Future<UiAppHarness> _app(
  WidgetTester tester,
  _DownloadUiPort manager, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  addTearDown(manager.close);
  await tester.pumpWidget(harness.app(downloads: manager, textScale: scale));
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _openPlayerMenu(WidgetTester tester, UiAppHarness harness) async {
  harness.router.push('/player');
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('更多播放操作'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('routed quality pickers preserve choices on cancellation', (
    tester,
  ) async {
    final harness = await _app(tester, _DownloadUiPort());
    harness.router.go('/account/settings');
    await tester.pumpAndSettle();
    final preference = find.text('首选下载音质');
    await tester.ensureVisible(preference);
    await tester.pumpAndSettle();
    await tester.tap(preference.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(KgChoiceRow), findsNWidgets(AudioQuality.values.length));
    expect(
      tester
          .widget<KgChoiceRow>(find.widgetWithText(KgChoiceRow, 'DSD'))
          .detail,
      AudioQuality.superQuality.detail,
    );
    await tester.tap(find.text('取消').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(KgChoiceRow), findsNothing);
    expect(
      harness.settings.settings.defaultDownloadQuality,
      AudioQuality.standard,
    );
    await tester.tap(preference.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('无损').hitTestable());
    await tester.pumpAndSettle();
    expect(harness.settings.settings.defaultDownloadQuality, AudioQuality.flac);

    harness.router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-player-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('切换播放音质'));
    await tester.pumpAndSettle();
    final menu = find.byKey(const ValueKey('glass-popup-bubble'));
    expect(menu, findsOneWidget);
    final high = find.descendant(of: menu, matching: find.text('高品'));
    final row = find.ancestor(of: high, matching: find.byType(KgChoiceRow));
    expect(tester.widget<KgChoiceRow>(row).detail, AudioQuality.high.detail);
    final standard = find.descendant(of: menu, matching: find.text('标准'));
    expect(
      tester
          .widget<KgChoiceRow>(
            find.ancestor(of: standard, matching: find.byType(KgChoiceRow)),
          )
          .selected,
      isTrue,
    );
    await tester.tap(high);
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget, reason: 'unavailable source cannot commit');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(harness.router.routerDelegate.state.uri.path, '/player');
    expect(harness.handler.qualityState.requested, AudioQuality.standard);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom player download enqueues selected quality', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    await _openPlayerMenu(tester, harness);
    await tester.tap(find.text('下载为…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下载音质').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('无损'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下载 1 首').hitTestable());
    await tester.pumpAndSettle();
    expect(manager.queued?.preferred, AudioQuality.flac);
    expect(manager.queued?.allowLower, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('player downloads directly and menu changes to queue entry', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    await _openPlayerMenu(tester, harness);
    await tester.tap(find.text('下载歌曲'));
    await tester.pumpAndSettle();
    expect(manager.queued?.preferred, AudioQuality.standard);
    await tester.tap(find.byTooltip('更多播放操作'));
    await tester.pumpAndSettle();
    expect(find.text('下载歌曲'), findsNothing);
    await tester.tap(find.text('查看下载进度'));
    await tester.pumpAndSettle();
    expect(find.text('下载管理'), findsOneWidget);
    expect(find.textContaining('排队中'), findsOneWidget);
    expect(find.text('首选下载音质'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'large-text landscape keeps quality and confirmation actionable',
    (tester) async {
      final manager = _DownloadUiPort();
      final harness = await _app(tester, manager, scale: 2);
      await _openPlayerMenu(tester, harness);
      await tester.tap(find.text('下载为…'));
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(568, 320));
      await tester.pumpAndSettle();
      expect(find.text('下载音质').hitTestable(), findsOneWidget);
      expect(find.text('下载 1 首').hitTestable(), findsOneWidget);
      await tester.tap(find.text('下载音质').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('选择下载音质'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final layout in [
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(320, 568), scale: 2.0),
  ]) {
    testWidgets('offline selection and removal clear the player at $layout', (
      tester,
    ) async {
      final manager = _DownloadUiPort();
      final harness = await _app(
        tester,
        manager,
        size: layout.size,
        scale: layout.scale,
      );
      manager.fixture = (
        jobs: [_job(harness.handler.songs.first, DownloadState.ready)],
        groups: [],
      );
      manager._updates.add(manager.fixture);
      harness.router.go('/library/downloads');
      await tester.pumpAndSettle();

      await tester.tap(find.text('选择').hitTestable());
      await tester.pumpAndSettle();
      final item = find.byKey(const ValueKey('downloaded-1'));
      await tester.tap(item.hitTestable());
      await tester.pumpAndSettle();
      final footer = find.text('移除 1 项').hitTestable();
      expect(footer, findsOneWidget);
      final button = find.widgetWithText(FilledButton, '移除 1 项');
      expect(
        tester.getBottomLeft(item).dy,
        lessThanOrEqualTo(tester.getTopLeft(button).dy),
      );

      final player = find.byType(MiniPlayer);
      expect(
        tester.getBottomLeft(footer).dy,
        lessThan(tester.getTopLeft(player).dy),
      );
      await tester.tap(footer);
      await tester.pumpAndSettle();
      expect(find.text('移除 1 个下载？'), findsOneWidget);
      await tester.tap(find.text('移除').hitTestable());
      await tester.pumpAndSettle();
      expect(manager.removed, [1]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('paused shared track has a scoped removal only', (tester) async {
    final manager = _DownloadUiPort()..backgroundAvailable = false;
    final harness = await _app(tester, manager);
    final row = _job(harness.handler.songs.first, DownloadState.transferring);
    final batch = DownloadGroup(
      id: 7,
      owner: 1,
      title: '暂停中的歌单',
      paused: true,
      createdAt: DateTime(2026),
    );
    manager.fixture = (
      jobs: [row],
      groups: [
        (group: batch, jobs: [row]),
      ],
    );
    manager._updates.add(manager.fixture);
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    expect(find.text('请保持应用在前台'), findsOneWidget);
    await tester.tap(find.text('暂停中的歌单').hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('此批已暂停'), findsOneWidget);
    await tester.tap(find.byTooltip('${row.song.title}的下载操作').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('取消所有批次中的该下载'), findsNothing);
    expect(find.text('暂停'), findsNothing);
    await tester.tap(find.text('移出本批次').hitTestable());
    await tester.pumpAndSettle();
    expect(manager.scoped, [(7, 1)]);
    expect(manager.removed, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
