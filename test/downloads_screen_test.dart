import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/design_system/kg_choice_row.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:kgmusic/core/library/library_repository.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/search_page.dart';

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
  List<String> submittedSongIds = const [];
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
    final tracks = songs.toList();
    submittedSongIds = tracks.map((song) => song.id).toList();
    final song = tracks.first;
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
  Brightness brightness = Brightness.light,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final harness = await UiAppHarness.create();
  addTearDown(harness.dispose);
  addTearDown(manager.close);
  await tester.pumpWidget(
    harness.app(
      downloads: manager,
      textScale: scale,
      theme: buildKgTheme(brightness: brightness),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _openPlayerMenu(WidgetTester tester, UiAppHarness harness) async {
  harness.router.push('/player');
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('更多播放操作'));
  await tester.pumpAndSettle();
}

Future<void> _showDownloadFailure(WidgetTester tester, String title) async {
  final menu = find.byTooltip('$title的下载操作');
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu.hitTestable());
  await tester.pumpAndSettle();
  await tester.tap(find.text('查看失败详情').hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _dismissDownloadFailure(WidgetTester tester) async {
  await tester.tap(find.text('知道了').hitTestable());
  await tester.pumpAndSettle();
}

const _downloadPlaylist = Playlist(
  name: '测试歌单',
  localId: 'remote:5',
  listId: 5,
  count: 905,
  isPrivate: false,
  isMyFavorite: false,
  isDefaultCollect: false,
);

class _PlaylistDownloadLibrary extends Fake implements LibraryRepository {
  _PlaylistDownloadLibrary(this.snapshot);

  final Future<List<Song>> Function() snapshot;
  int requests = 0;

  @override
  Future<SearchPage> loadPlaylistPage(
    String localId, {
    int page = 1,
    int pageSize = 100,
    bool forceRefresh = false,
  }) async =>
      SearchPage(songs: const [], page: page, pageSize: pageSize, total: 0);

  @override
  Future<List<Song>> downloadSnapshot(String localId) {
    expect(localId, _downloadPlaylist.localId);
    requests++;
    return snapshot();
  }
}

Future<void> _openPlaylistDownload(
  WidgetTester tester,
  _DownloadUiPort manager,
  _PlaylistDownloadLibrary library, {
  String action = '整张歌单下载为…',
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  // A fitted GlassModalSheet sizes from MediaQuery, not only render constraints.
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final harness = await UiAppHarness.create(playlists: [_downloadPlaylist]);
  addTearDown(harness.dispose);
  addTearDown(manager.close);
  await tester.pumpWidget(
    harness.app(downloads: manager, library: library, textScale: textScale),
  );
  unawaited(
    harness.router.push(
      '/playlist',
      extra: const PlaylistTarget.library(_downloadPlaylist),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('歌单下载'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'whole-playlist chooser stays fitted through delayed pagination',
    (tester) async {
      final manager = _DownloadUiPort();
      final pending = Completer<List<Song>>();
      final library = _PlaylistDownloadLibrary(() => pending.future);
      await _openPlaylistDownload(tester, manager, library);

      final quality = find.text('下载音质');
      final pendingAction = find.widgetWithText(KgGlassAction, '正在准备歌曲清单');
      expect(quality.hitTestable(), findsOneWidget);
      expect(tester.widget<KgGlassAction>(pendingAction).onPressed, isNull);
      final qualityBefore = tester.getRect(quality);
      final actionBefore = tester.getRect(pendingAction);
      expect(qualityBefore.top, greaterThan(844 * .52));
      expect(actionBefore.height, greaterThanOrEqualTo(44));

      await tester.tap(quality);
      await tester.pumpAndSettle();
      expect(find.text('选择下载音质'), findsOneWidget);
      await tester.tap(find.text('无损').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('无损').hitTestable(), findsOneWidget);

      final songs = [
        for (var id = 1; id <= 905; id++)
          Song(id: 'song:$id', title: 'Track $id', hashes: const AudioHashes()),
      ];
      expect(library.requests, 1);
      pending.complete([...songs, songs.first]);
      final ready = find.widgetWithText(KgGlassAction, '下载 905 首');
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getRect(quality).top, closeTo(qualityBefore.top, 2));
        expect(tester.getRect(ready).bottom, closeTo(actionBefore.bottom, 2));
      }
      await tester.tap(ready.hitTestable());
      await tester.pumpAndSettle();
      expect(manager.submittedSongIds, songs.map((song) => song.id));
      expect(manager.queued?.preferred, AudioQuality.flac);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'short landscape track selection retries without losing quality',
    (tester) async {
      final manager = _DownloadUiPort();
      final pending = Completer<List<Song>>();
      var attempts = 0;
      final library = _PlaylistDownloadLibrary(() {
        if (attempts++ == 0) return Future.error(StateError('offline'));
        return pending.future;
      });
      await _openPlaylistDownload(
        tester,
        manager,
        library,
        action: '选择歌曲下载',
        size: const Size(568, 320),
        textScale: 2,
      );
      final quality = find.text('下载音质');
      final retry = find.text('加载失败，重试');
      expect(retry.hitTestable(), findsOneWidget);
      await tester.ensureVisible(quality);
      await tester.tap(quality.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('选择下载音质'), findsOneWidget);
      final high = find.text('高品');
      await tester.ensureVisible(high);
      await tester.pumpAndSettle();
      expect(high.hitTestable(), findsOneWidget);
      await tester.tap(high.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(retry.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('正在准备歌曲清单'), findsOneWidget);
      pending.complete([
        for (var id = 1; id <= 30; id++)
          Song(id: 'song:$id', title: '可选择歌曲 $id', hashes: const AudioHashes()),
      ]);
      await tester.pumpAndSettle();
      final selectAll = find.text('全选 30 首');
      await tester.ensureVisible(selectAll);
      await tester.pumpAndSettle();
      await tester.tap(selectAll.hitTestable());
      await tester.pumpAndSettle();
      final submit = find.text('下载 30 首');
      expect(submit.hitTestable(), findsOneWidget);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(manager.submittedSongIds, hasLength(30));
      expect(manager.queued?.preferred, AudioQuality.high);
      expect(library.requests, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'queue hierarchy counts unique tasks and keeps groups reachable',
    (tester) async {
      final manager = _DownloadUiPort();
      final harness = await _app(tester, manager);
      final active = _job(
        harness.handler.songs.first,
        DownloadState.transferring,
      );
      const song = Song(
        id: 'dsd',
        title: '另一首歌',
        hashes: AudioHashes(standard: 'std', superHash: 'dsd'),
      );
      final failed = _job(
        song,
        DownloadState.failed,
        id: 2,
        quality: AudioQuality.superQuality,
        failure: DownloadProblem.qualityUnavailable,
      );
      final batch = DownloadGroup(
        id: 1,
        owner: 1,
        title: '混合批次',
        paused: false,
        createdAt: DateTime(2026),
      );
      manager.publish((
        jobs: [active, failed, failed],
        groups: [
          (group: batch, jobs: [active, failed, failed]),
        ],
      ));
      harness.router.go('/library/downloads?tab=queue');
      await tester.pumpAndSettle();
      expect(find.text('下载队列'), findsOneWidget);
      expect(find.text('1 项处理中 · 1 项需处理'), findsOneWidget);
      expect(find.byKey(const ValueKey('download-job-2')), findsOneWidget);
      final firstArt = find.descendant(
        of: find.byKey(const ValueKey('download-job-1')),
        matching: find.byType(SongArtwork),
      );
      expect(
        tester.getRect(find.text('下载任务')).left,
        closeTo(tester.getRect(firstArt).left, 1),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('download-job-2'))).height,
        lessThan(100),
      );
      expect(find.textContaining('原任务和批次不变'), findsNothing);
      await tester.tap(find.text('混合批次').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('0/2 已完成 · 1 失败'), findsOneWidget);
      expect(find.byKey(const ValueKey('download-job-2')), findsOneWidget);
      expect(find.byTooltip('查看下载任务').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('download preferences stay in the downloads route', (
    tester,
  ) async {
    final manager = _DownloadUiPort();
    final harness = await _app(tester, manager);
    harness.router.go('/library/downloads?tab=queue');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下载偏好设置'));
    await tester.pumpAndSettle();
    expect(find.text('下载偏好'), findsOneWidget);
    expect(harness.router.state.uri.path, '/library/downloads');
    await tester.tap(find.text('首选下载音质').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('无损').hitTestable());
    await tester.pumpAndSettle();
    expect(harness.settings.settings.defaultDownloadQuality, AudioQuality.flac);
    expect(find.text('下载偏好'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    expect(find.textContaining('检查网络连接'), findsNothing);
    await _showDownloadFailure(tester, song.title);
    expect(find.textContaining('检查网络连接'), findsOneWidget);
    await _dismissDownloadFailure(tester);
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
    expect(tester.widget<KgGlassAction>(retry).onPressed, isNull);
    expect(manager.resumed, [1]);
    expect(manager.queued, isNull);
    manager.completingRetry!.complete();
    await tester.pumpAndSettle();
    expect(find.text('已提交重试，不会更改音质'), findsOneWidget);
    await _showDownloadFailure(tester, other.title);
    expect(find.textContaining('释放存储空间'), findsOneWidget);
    await _dismissDownloadFailure(tester);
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
    final retry = find.byTooltip('重试移除');
    expect(find.textContaining('移除未完成'), findsOneWidget);
    expect(find.byTooltip('重试下载'), findsNothing);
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
    expect(find.textContaining('没有可下载的完整音频'), findsOneWidget);
    expect(find.byKey(const ValueKey('download-recovery-2')), findsNothing);
    await _showDownloadFailure(tester, unavailable.song.title);
    expect(find.textContaining('试听不支持下载'), findsOneWidget);
    await _dismissDownloadFailure(tester);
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

    expect(tester.widget<KgGlassAction>(choose).onPressed, isNotNull);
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
    expect(find.textContaining('此批已暂停。前往下载任务'), findsNothing);
    await _showDownloadFailure(tester, row.song.title);
    expect(find.textContaining('此批已暂停。前往下载任务'), findsOneWidget);
    await _dismissDownloadFailure(tester);
    expect(find.byTooltip('重试下载'), findsNothing);
    await tester.tap(find.byTooltip('查看下载任务').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byTooltip('重试下载').hitTestable(), findsOneWidget);
    expect(manager.fixture.groups.single.group.paused, isTrue);
    expect(manager.resumed, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'dark short landscape keeps recovery and batch actions reachable',
    (tester) async {
      final manager = _DownloadUiPort();
      final harness = await _app(
        tester,
        manager,
        size: const Size(665, 320),
        scale: 2,
        brightness: Brightness.dark,
      );
      final song = harness.handler.songs.first;
      final failed = _job(
        song,
        DownloadState.failed,
        failure: DownloadProblem.network,
      );
      final batch = DownloadGroup(
        id: 1,
        owner: 1,
        title: '横屏批次',
        paused: false,
        createdAt: DateTime(2026),
      );
      manager.publish((
        jobs: [failed],
        groups: [
          (group: batch, jobs: [failed]),
        ],
      ));
      harness.router.go('/library/downloads?tab=queue');
      await tester.pumpAndSettle();
      expect(find.text('1 项需处理'), findsOneWidget);
      Future<void> reveal(Finder target) async {
        // A floating playback control can cover the viewport's midpoint.
        // Exercise the real list offsets, then tap the actual hit target.
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        for (
          var offset = 0.0;
          offset <= position.maxScrollExtent;
          offset += 12
        ) {
          position.jumpTo(offset);
          await tester.pump();
          if (target.hitTestable().evaluate().isNotEmpty) return;
        }
        fail('No reachable scroll position for $target');
      }

      final recovery = find.byTooltip('重试下载');
      await reveal(recovery);
      final size = tester.getSize(
        find.byKey(const ValueKey('download-recovery-1')),
      );
      expect(size.shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(recovery.hitTestable());
      await tester.pump();
      expect(manager.resumed, [1]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final batchRow = find.text('横屏批次');
      await reveal(batchRow);
      await tester.tap(batchRow.hitTestable());
      await tester.pumpAndSettle();
      await reveal(find.byTooltip('返回批次列表'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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
    final high = find.widgetWithText(GlassMenuItem, '高品');
    final standard = find.widgetWithText(GlassMenuItem, '标准');
    expect(
      tester.widget<GlassMenuItem>(high).subtitle,
      AudioQuality.high.detail,
    );
    expect(tester.widget<GlassMenuItem>(standard).semanticsSelected, isTrue);
    await tester.tap(high);
    await tester.pumpAndSettle();
    expect(high, findsOneWidget, reason: 'unavailable source cannot commit');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(high, findsNothing);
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
      tester.view.physicalSize = const Size(568, 320);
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
      final button = find.widgetWithText(KgGlassAction, '移除 1 项');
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
