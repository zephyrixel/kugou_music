import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/cache/music_repository.dart';
import 'package:kgmusic/core/database/app_database.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/search_emphasis.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/song_codec.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/player/playback_queue_store.dart';
import 'package:kgmusic/core/native/music_sdk.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/features/search/search_screen.dart';

import 'support/ui_app_harness.dart';

void main() {
  test(
    'only em has semantics; ranges survive entities and supplementary glyphs',
    () {
      final value = SearchEmphasis.parse(
        '<EM>周杰</EM><em>伦</em> &amp; <em>&#x1F3B5;</em> &lt;b&gt;',
      );
      expect(value.text, '周杰伦 & 🎵 <b>');
      expect(value.ranges, [(start: 0, end: 3), (start: 6, end: 8)]);
      expect(SearchEmphasis.parse('A &amp; B <3').text, 'A & B <3');
      expect(SearchEmphasis.parse('&lt;em&gt; &amp;lt;').ranges, isEmpty);
      expect(SearchEmphasis.parse('&lt;em&gt; &amp;lt;').text, '<em> &lt;');
    },
  );

  test('unpaired markers are inert and nesting remains bounded', () {
    final value = SearchEmphasis.parse('</em>前<em>外<em>命中</em>尾<em');
    expect(value.text, '前外命中尾');
    expect(value.ranges, [(start: 2, end: 4)]);
    final literal = SearchEmphasis.parse('X <em title="y"> A < 3');
    expect(literal.text, 'X <em title="y"> A < 3');
    expect(literal.ranges, isEmpty);
  });

  test(
    'live and already-cached search results both yield clean metadata',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final remote = _SearchSdk();
      final lookup = MusicRepository(remote, database);
      final fresh = await lookup.search('jay').last;
      final cached = await lookup.search('jay').last;
      for (final page in [fresh, cached]) {
        final song = page.songs.single;
        expect(song.title, '晴天');
        expect(song.artist, '周杰伦');
        expect(song.album, '叶惠美');
        expect(song.id, _markedSong.id);
        expect(song.hashes.standard, 'unchanged-hash');
        expect(page.hits.single.highlights?.subtitle, [
          (start: 0, end: 3),
          (start: 6, end: 9),
        ]);
      }
      expect(remote.songCalls, 1);

      final playlist = (await lookup.searchPlaylists('jay').last).items.single;
      expect(playlist.name, '周杰伦 & 经典');
      expect(playlist.creatorName, '听众');
      expect(playlist.intro, '按年代');
      expect(playlist.globalCollectionId, 'unchanged-list');
      expect(playlist.highlights?.title, [(start: 0, end: 3)]);
      expect(playlist.highlights?.subtitle, [(start: 0, end: 2)]);

      final normal = await lookup.publicPlaylistTracks('literal').last;
      expect(normal.songs.single.title, _markedSong.title);
      expect(normal.hits.single.highlights, isNull);
    },
  );

  test(
    'restores legacy search queues without reparsing new snapshots',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final store = PlaybackQueueStore(database);
      Future<void> oldQueue(int account, String kind) => database
          .into(database.storedPlaybackQueues)
          .insert(
            StoredPlaybackQueuesCompanion.insert(
              userId: Value(account),
              codecVersion: 2,
              payload: jsonEncode({
                'origin': {'kind': kind},
                'songs': [SongCodec.encode(_markedSong)],
                'positionMs': 123000,
              }),
              updatedAt: database.now(),
            ),
          );
      await oldQueue(1, 'search');
      await oldQueue(2, 'libraryPlaylist');
      final legacy = (await store.read(1))!;
      expect(legacy.request.songs.single.artist, '周杰伦');
      expect(legacy.request.songs.single.id, _markedSong.id);
      expect(legacy.positionMs, 123000);
      expect(
        (await store.read(2))!.request.songs.single.artist,
        _markedSong.artist,
      );

      await store.write(
        1,
        PlaybackQueueSnapshot(
          request: PlaybackQueueRequest(
            origin: const PlaybackQueueOrigin(
              kind: PlaybackQueueOriginKind.search,
              title: '搜索结果',
            ),
            songs: [
              _markedSong.copyWith(
                title: '<em>字面歌词</em>',
                artist: '周杰伦',
                album: '叶惠美',
              ),
            ],
          ),
          currentIndex: 0,
          order: PlaybackOrder.sequential,
        ),
      );
      expect(
        (await store.read(1))!.request.songs.single.title,
        '<em>字面歌词</em>',
      );
    },
  );

  testWidgets(
    'real search route styles the server hit and uses clean song data',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = MusicRepository(_SearchSdk(), database);
      // Warm through the real repository so the widget test also covers a
      // pre-existing search cache. No live request, login or production data.
      await tester.runAsync(() async {
        await repository.search('jay', userId: 1).last;
        await repository.searchPlaylists('jay', userId: 1).last;
      });

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 760);
      addTearDown(tester.view.reset);
      final harness = await UiAppHarness.create();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(music: repository, textScale: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('搜索').hitTestable());
      await tester.pumpAndSettle();
      final editor = find.descendant(
        of: find.byType(SearchScreen),
        matching: find.byType(EditableText),
      );
      await tester.enterText(editor, 'jay');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.runAsync(() async {
        await repository.search('jay', userId: 1).last;
      });
      await tester.pumpAndSettle();

      Text styled(String label) => tester.widget<Text>(
        find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == label),
      );
      final artist = styled('周杰伦 · 叶惠美');
      expect(artist.maxLines, 1);
      expect(artist.overflow, TextOverflow.ellipsis);
      final spans = (artist.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((span) => span.text), ['周杰伦', ' · ', '叶惠美']);
      expect(spans.first.style!.fontWeight, FontWeight.w700);
      expect(spans[1].style, isNull);
      expect(find.textContaining('<em>'), findsNothing);
      final tile = tester.widget<SongTile>(
        find.byType(SongTile).hitTestable().first,
      );
      expect(tile.song.artistLabel, '周杰伦');
      expect(tile.song.hashes.standard, 'unchanged-hash');

      await tester.tap(find.text('歌单').hitTestable().first);
      await tester.runAsync(() async {
        await repository.searchPlaylists('jay', userId: 1).last;
      });
      await tester.pumpAndSettle();
      expect(styled('周杰伦 & 经典').textSpan!.toPlainText(), '周杰伦 & 经典');
      expect(styled('听众 · 1 首').textSpan!.toPlainText(), '听众 · 1 首');
      expect(find.textContaining('<em>'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

const _markedSong = Song(
  id: 'unchanged-song',
  title: '晴<em>天</em>',
  artist: '<em>周杰伦</em>',
  album: '<em>叶惠美</em>',
  hashes: AudioHashes(standard: 'unchanged-hash'),
);

class _SearchSdk extends Fake implements BrowseSdk {
  int songCalls = 0;

  @override
  Future<SearchPage> search(
    String keyword, {
    int page = 1,
    int pageSize = 30,
  }) async {
    songCalls++;
    return SearchPage(
      songs: const [_markedSong],
      page: page,
      pageSize: pageSize,
      total: 1,
    );
  }

  @override
  Future<SearchPage> publicPlaylistTracks(
    String globalCollectionId, {
    int page = 1,
    int pageSize = 50,
  }) async =>
      SearchPage(songs: const [_markedSong], page: page, pageSize: pageSize);

  @override
  Future<PlaylistSearchPage> searchPlaylists(
    String keyword, {
    int page = 1,
    int pageSize = 30,
  }) async => PlaylistSearchPage(
    items: const [
      PlaylistSearchHit(
        name: '<em>周杰伦</em> &amp; 经典',
        creatorName: '<em>听众</em>',
        intro: '<em>按年代</em>',
        globalCollectionId: 'unchanged-list',
        songCount: 1,
      ),
    ],
    page: page,
    pageSize: pageSize,
    total: 1,
  );
}
