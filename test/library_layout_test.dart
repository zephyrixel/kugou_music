import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/library/library_models.dart';
import 'package:kgmusic/core/library/library_repository.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/search_page.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/song_tile.dart';
import 'package:kgmusic/features/playlists/library_playlist_screen.dart';

import 'support/ui_app_harness.dart';

const _owned = Playlist(
  localId: 'remote:174',
  listId: 174,
  name: '本地歌单',
  isPrivate: true,
  isMyFavorite: false,
  isDefaultCollect: false,
  tracksLoaded: true,
);

void main() {
  testWidgets('library shows a real playlist route and only explicit pins', (
    tester,
  ) async {
    final library = _Library();
    final harness = await UiAppHarness.create(playlists: [_owned]);
    addTearDown(library.close);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    harness.router.go('/library');
    await tester.pumpWidget(harness.app(library: library, textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.text('资料库').first).height, lessThan(112));
    expect(find.byTooltip('创建歌单').hitTestable(), findsOneWidget);
    expect(find.text('已置顶'), findsNothing);
    expect(find.text(_owned.name), findsNothing);
    await tester.tap(find.text('歌单').hitTestable());
    await tester.pumpAndSettle();
    expect(harness.router.state.uri.path, '/library/playlists');
    expect(find.text(_owned.name).hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('置顶：${_owned.name}'));
    await tester.pumpAndSettle();
    expect(library.pinWrites.single, (1, _owned.localId!, true));

    harness.router.go('/library');
    await tester.pumpAndSettle();
    expect(find.text('已置顶').hitTestable(), findsOneWidget);
    expect(find.text(_owned.name).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty editable playlist searches and adds to the same id', (
    tester,
  ) async {
    final library = _Library();
    final harness = await UiAppHarness.create(playlists: [_owned]);
    addTearDown(library.close);
    addTearDown(harness.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    harness.router.go('/library');
    await tester.pumpWidget(
      harness.app(library: library, playlistWindow: library.trackWindow),
    );
    await tester.pumpAndSettle();
    unawaited(
      harness.router.push(
        '/playlist',
        extra: const PlaylistTarget.library(_owned),
      ),
    );
    await tester.pumpAndSettle();
    final add = find.text('添加歌曲');
    expect(add, findsOneWidget);
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'demo');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final song = harness.handler.songs.first;
    await tester.tap(
      find
          .descendant(
            of: find.byType(SongTile),
            matching: find.text(song.title),
          )
          .hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(library.adds.single, (_owned.localId, song.id));
    expect(find.byType(LibraryPlaylistScreen), findsOneWidget);
    expect(find.text(song.title).hitTestable(), findsWidgets);
    expect(find.text('添加歌曲'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Library extends Fake implements LibraryRepository {
  final pinWrites = <(int, String, bool)>[];
  final adds = <(String, String)>[];
  final _pins = StreamController<List<String>>.broadcast();
  final _tracks = StreamController<LibraryPlaylistWindow>.broadcast();
  List<String> _currentPins = [];

  Stream<LibraryPlaylistWindow> get trackWindow async* {
    yield const LibraryPlaylistWindow.empty();
    yield* _tracks.stream;
  }

  Future<void> close() async {
    await _pins.close();
    await _tracks.close();
  }

  @override
  Stream<List<String>> watchPinnedPlaylistIds(int userId) async* {
    yield _currentPins;
    yield* _pins.stream;
  }

  @override
  Future<void> setPlaylistPinned(
    int userId,
    String localId, {
    required bool pinned,
  }) async {
    pinWrites.add((userId, localId, pinned));
    _currentPins = pinned ? [localId] : [];
    _pins.add(_currentPins);
  }

  @override
  Future<SearchPage> loadPlaylistPage(
    String localId, {
    required int page,
    int pageSize = 100,
    bool forceRefresh = false,
  }) async =>
      SearchPage(songs: const [], page: page, pageSize: pageSize, total: 0);

  @override
  Future<void> addSong(String playlistLocalId, Song song) async {
    adds.add((playlistLocalId, song.id));
    _tracks.add(LibraryPlaylistWindow([song], contiguousTracks: 1));
  }
}
