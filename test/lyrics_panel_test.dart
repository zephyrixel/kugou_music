import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/models/lyric.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/native/lyrics_sdk.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';

void main() {
  const song = Song(
    id: 'mix:1',
    title: '测试',
    mixSongId: 1,
    hashes: AudioHashes(standard: 'hash'),
  );
  const document = LyricDocument(
    format: LyricFormat.krc,
    offsetMs: -100,
    lines: [
      LyricLine(startMs: 1000, durationMs: 500, text: '第一句'),
      LyricLine(startMs: 2000, durationMs: 500, text: '第二句'),
    ],
  );

  testWidgets('tapping a lyric line seeks to its adjusted start', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final positions = StreamController<Duration>.broadcast();
    addTearDown(positions.close);
    Duration? sought;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          lyricsSdkProvider.overrideWithValue(_StaticLyricsSdk(document)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 320,
              child: LyricsPanel(
                song: song,
                positionStream: positions.stream,
                onSeek: (position) async => sought = position,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final lyric = find.bySemanticsLabel('第二句');
    expect(lyric, findsOneWidget);
    final before = tester.getSemantics(lyric);
    expect(before.flagsCollection.isButton, isTrue);
    expect(before.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    await tester.tap(find.text('第二句'));
    await tester.pump();
    expect(sought, const Duration(milliseconds: 1900));
    positions.add(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(lyric).flagsCollection.isSelected,
      Tristate.isTrue,
    );
  });

  testWidgets('active lyric line follows height-only viewport changes', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final positions = StreamController<Duration>.broadcast();
    addTearDown(positions.close);

    await tester.binding.setSurfaceSize(const Size(390, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          lyricsSdkProvider.overrideWithValue(_StaticLyricsSdk(document)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 320,
              child: LyricsPanel(
                song: song,
                positionStream: positions.stream,
                onSeek: (_) async {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    positions.add(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final offset = scroll.position.pixels;
    await tester.binding.setSurfaceSize(const Size(390, 56));
    await tester.pumpAndSettle();

    expect(scroll.position.pixels, isNot(closeTo(offset, 1)));
    expect(
      tester.getCenter(find.text('第二句')).dy,
      closeTo(tester.getCenter(find.byType(LyricsPanel)).dy, 1),
    );
  });

  testWidgets('a late seek never takes over a manually scrolled viewport', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final positions = StreamController<Duration>.broadcast();
    addTearDown(positions.close);
    final seek = Completer<void>();
    final manyLines = LyricDocument(
      format: LyricFormat.krc,
      offsetMs: 0,
      lines: List.generate(
        24,
        (i) => LyricLine(startMs: 1000 * i, durationMs: 1000, text: '歌词 $i'),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          lyricsSdkProvider.overrideWithValue(_StaticLyricsSdk(manyLines)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 320,
              child: LyricsPanel(
                song: song,
                positionStream: positions.stream,
                onSeek: (_) => seek.future,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('歌词 1'));
    await tester.drag(find.byType(LyricsPanel), const Offset(0, -300));
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    final manualOffset = scroll.position.pixels;
    expect(manualOffset, greaterThan(200));
    expect(find.text('回到当前歌词'), findsOneWidget);
    // The player can acknowledge a click after a later scroll or device seek.
    positions.add(const Duration(seconds: 1));
    seek.complete();
    await tester.pumpAndSettle();

    expect(scroll.position.pixels, closeTo(manualOffset, 1));
    expect(find.text('回到当前歌词'), findsOneWidget);
    await tester.tap(find.text('回到当前歌词'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('歌词 1')).dy,
      closeTo(tester.getCenter(find.byType(LyricsPanel)).dy, 1),
    );

    positions.add(const Duration(seconds: 20));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(
      tester.getCenter(find.text('歌词 20')).dy,
      closeTo(tester.getCenter(find.byType(LyricsPanel)).dy, 1),
    );
  });

  testWidgets('two seek completions cannot rewind to an older tapped line', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final seeks = <Completer<void>>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          lyricsSdkProvider.overrideWithValue(_StaticLyricsSdk(document)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 320,
              child: LyricsPanel(
                song: song,
                positionStream: const Stream.empty(),
                onSeek: (_) {
                  final seek = Completer<void>();
                  seeks.add(seek);
                  return seek.future;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('第一句'));
    await tester.tap(find.text('第二句'));
    expect(seeks, hasLength(2));
    seeks.last.complete();
    await tester.pumpAndSettle();
    final next = tester.getCenter(find.text('第二句')).dy;
    seeks.first.complete();
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('第二句')).dy, closeTo(next, 1));
  });

  testWidgets('failed load exposes a retry action', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final remote = _RetryLyricsSdk(document);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          lyricsSdkProvider.overrideWithValue(remote),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 320,
              child: LyricsPanel(
                song: song,
                positionStream: const Stream.empty(),
                onSeek: (_) async {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('歌词加载失败'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('第一句'), findsOneWidget);
    expect(remote.calls, 2);
  });
}

class _StaticLyricsSdk implements LyricsSdk {
  const _StaticLyricsSdk(this.document);
  final LyricDocument document;

  @override
  Future<LyricDocument?> fetchLyrics(Song song) async => document;
}

class _RetryLyricsSdk implements LyricsSdk {
  _RetryLyricsSdk(this.document);
  final LyricDocument document;
  int calls = 0;

  @override
  Future<LyricDocument?> fetchLyrics(Song song) async {
    calls += 1;
    if (calls == 1) throw StateError('offline');
    return document;
  }
}
