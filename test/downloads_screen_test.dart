import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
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
import 'package:kgmusic/core/widgets/song_artwork.dart';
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
  final resumed = <int>[];
  Completer<void>? completingRetry;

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
      id: fixture.jobs.length + 1,
      quality: quality,
      allowLower: allowLower,
    );
    publish((jobs: [...fixture.jobs, queued!], groups: fixture.groups));
    return 1;
  }

  void publish(DownloadView view) {
    fixture = view;
    _updates.add(view);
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

  @override
  Future<void> resume(int id) async {
    resumed.add(id);
    await completingRetry?.future;
  }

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
  int id = 1,
  DownloadProblem? failure,
}) => AudioDownload(
  id: id,
  owner: 1,
  songId: song.id,
  songData: jsonEncode(SongCodec.encode(song)),
  requestedQuality: quality.name,
  actualQuality: state == DownloadState.ready ? quality.name : null,
  allowLower: allowLower,
  resourceVersion: downloadVersion(song, quality, allowLower),
  state: state.name,
  problem: failure?.name,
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
  testWidgets(
    'queue checkpoints update one row and completion updates its batch',
    (tester) async {
      final manager = _DownloadUiPort();
      final harness = await _app(tester, manager);
      final active = _job(
        harness.handler.songs.first,
        DownloadState.transferring,
      ).copyWith(totalBytes: const Value(4096));
      final other = _job(
        harness.handler.songs.last,
        DownloadState.queued,
        id: 2,
      );
      final group = DownloadGroup(
        id: 1,
        owner: 1,
        title: '同一批次',
        paused: false,
        createdAt: DateTime(2026),
      );
      DownloadView snapshot(AudioDownload row) => (
        jobs: [row, other.copyWith()],
        groups: [
          (group: group, jobs: [row, other]),
        ],
      );
      manager.fixture = snapshot(active);
      harness.router.go('/library/downloads?tab=queue');
      await tester.pumpAndSettle();
      await tester.tap(find.text('同一批次').hitTestable());
      await tester.pumpAndSettle();

      final otherArtwork = find.descendant(
        of: find.byKey(const ValueKey('download-job-2')),
        matching: find.byType(SongArtwork),
      );
      final retained = tester.widget<SongArtwork>(otherArtwork);
      manager.publish(snapshot(active.copyWith(receivedBytes: 1024)));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 KB / 4 KB'), findsOneWidget);
      expect(find.text('0/2 已完成'), findsOneWidget);
      expect(tester.widget<SongArtwork>(otherArtwork), same(retained));

      manager.publish(
        snapshot(active.copyWith(state: DownloadState.ready.name)),
      );
      await tester.pumpAndSettle();
      expect(find.text('1/2 已完成'), findsOneWidget);
      expect(find.textContaining('标准 · 已完成'), findsOneWidget);
      await tester.tap(find.byTooltip('返回批次列表'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('download-job-1')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('failed download row offers one reachable retry with guidance', (
    tester,
  ) async {
    final manager = _DownloadUiPort()..completingRetry = Completer<void>();
    final harness = await _app(
      tester,
      manager,
      size: const Size(320, 568),
      scale: 2,
    );
    final song = harness.handler.songs.first;
    const other = Song(
      id: 'other-failure',
      title: '另一首',
      hashes: AudioHashes(standard: 'hash-2'),
    );
    manager.fixture = (
      jobs: [
        _job(song, DownloadState.failed, failure: DownloadProblem.network),
        _job(
          other,
          DownloadState.failed,
          id: 2,
          failure: DownloadProblem.storage,
        ),
      ],
      groups: [],
    );
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('download-recovery-1'));
    expect(find.textContaining('检查网络连接'), findsOneWidget);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    expect(retry.hitTestable(), findsOneWidget);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(find.bySemanticsLabel('重试下载：${song.title}，标准音质'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    expect(tester.getSize(retry).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(retry);
    await tester.pump();
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    expect(manager.resumed, [1]);
    expect(manager.queued, isNull);
    manager.completingRetry!.complete();
    await tester.pumpAndSettle();
    expect(find.text('已提交重试，不会更改音质'), findsOneWidget);
    expect(find.textContaining('释放存储空间'), findsOneWidget);
    expect(manager.removed, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed file removal only retries cleanup, never downloading', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    manager.fixture = (
      jobs: [
        _job(
          harness.handler.songs.first,
          DownloadState.removing,
          failure: DownloadProblem.storage,
        ),
      ],
      groups: [],
    );
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    final retry = find.text('重试移除');
    expect(find.textContaining('移除未完成'), findsOneWidget);
    expect(find.text('重试下载'), findsNothing);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(manager.removed, [1]);
    expect(manager.resumed, isEmpty);
    expect(manager.queued, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('alternative quality is explicit, never edits a shared job', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    const song = Song(
      id: 'recovery',
      title: '重试音质夹具',
      artist: '测试',
      hashes: AudioHashes(standard: 'standard', high: 'same', flac: 'same'),
    );
    final row = _job(
      song,
      DownloadState.failed,
      quality: AudioQuality.flac,
      failure: DownloadProblem.qualityUnavailable,
    );
    final unavailable = _job(
      harness.handler.songs.first,
      DownloadState.failed,
      id: 2,
      failure: DownloadProblem.unavailable,
    );
    final group = DownloadGroup(
      id: 7,
      owner: 1,
      title: '保留的批次',
      paused: true,
      createdAt: DateTime(2026),
    );
    manager.fixture = (
      jobs: [row, unavailable],
      groups: [
        (group: group, jobs: [row]),
      ],
    );
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    expect(find.textContaining('试听不支持下载'), findsOneWidget);
    expect(find.byKey(const ValueKey('download-recovery-2')), findsNothing);
    final choose = find.byKey(const ValueKey('download-recovery-1'));
    await tester.tap(choose.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('另选下载音质'), findsOneWidget);
    final alternative = find.byType(KgChoiceRow);
    expect(tester.widget<KgChoiceRow>(alternative).label, '标准');
    await tester.tap(find.text('取消').hitTestable());
    await tester.pumpAndSettle();
    await tester.pump();
    expect(manager.queued, isNull);

    expect(tester.widget<TextButton>(choose).onPressed, isNotNull);
    await tester.tap(choose.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('另选下载音质'), findsOneWidget);
    await tester.tap(find.text('标准').hitTestable());
    await tester.pumpAndSettle();
    expect(manager.queued?.preferred, AudioQuality.standard);
    expect(manager.queued?.allowLower, isFalse);
    expect(manager.fixture.groups.single.jobs.single.id, row.id);
    expect(manager.fixture.groups.single.group.paused, isTrue);
    expect(
      manager.fixture.jobs.first.failure,
      DownloadProblem.qualityUnavailable,
    );
    expect(manager.removed, isEmpty);
    expect(manager.resumed, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('paused failed batch returns to task recovery without retrying', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    final row = _job(
      harness.handler.songs.first,
      DownloadState.failed,
      failure: DownloadProblem.missing,
    );
    final group = DownloadGroup(
      id: 9,
      owner: 1,
      title: '暂停批次失败',
      paused: true,
      createdAt: DateTime(2026),
    );
    manager.fixture = (
      jobs: [row],
      groups: [
        (group: group, jobs: [row]),
      ],
    );
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    await tester.tap(find.text('暂停批次失败').hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('此批已暂停。前往下载任务'), findsOneWidget);
    expect(find.text('重试下载'), findsNothing);
    await tester.tap(find.text('查看下载任务').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('重试下载').hitTestable(), findsOneWidget);
    expect(manager.fixture.groups.single.group.paused, isTrue);
    expect(manager.resumed, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
