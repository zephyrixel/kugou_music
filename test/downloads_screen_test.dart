import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/auth/account_session.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/downloads/download_models.dart';
import 'package:kgmusic/core/models/account.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';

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
  AudioDownload? queued;
  @override
  bool get networkAllowed => true;
  @override
  Stream<bool> get networkChanges => const Stream.empty();

  @override
  Future<int> enqueue(
    String title,
    Iterable<Song> songs, {
    required AudioQuality quality,
    required bool allowLower,
  }) async {
    final song = songs.single;
    queued = AudioDownload(
      id: 1,
      owner: 1,
      songId: song.id,
      songData: jsonEncode(SongCodec.encode(song)),
      requestedQuality: quality.name,
      allowLower: allowLower,
      resourceVersion: 'fixture',
      state: DownloadState.queued.name,
      receivedBytes: 0,
      priority: 0,
      createdAt: DateTime(2026),
    );
    return 1;
  }

  @override
  Stream<DownloadView> watch(int owner) async* {
    yield (jobs: [if (queued case final item?) item], groups: []);
  }
}

void main() {
  testWidgets(
    'player menu enqueues the chosen quality and download manager renders it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final harness = await UiAppHarness.create();
      final manager = _DownloadUiPort();
      addTearDown(harness.dispose);
      addTearDown(manager.session.dispose);

      await tester.pumpWidget(harness.app(downloads: manager));
      await tester.pumpAndSettle();
      harness.router.push('/player');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('更多播放操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下载歌曲'));
      await tester.pumpAndSettle();
      expect(find.text('下载音质'), findsOneWidget);
      await tester.tap(find.byTooltip('选择下载音质'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('无损'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下载 1 首'));
      await tester.pumpAndSettle();
      expect(manager.queued?.preferred, AudioQuality.flac);
      expect(manager.queued?.allowLower, isFalse);

      harness.router.go('/library/downloads?tab=queue');
      await tester.pumpAndSettle();
      expect(find.text('下载管理'), findsOneWidget);
      expect(find.textContaining('排队中'), findsOneWidget);
      expect(find.text('首选下载音质'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
