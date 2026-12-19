import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter_test/flutter_test.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_scroll_edge.dart';
import 'package:kgmusic/features/playlists/playlist_header.dart';
import 'package:kgmusic/features/playlists/playlist_scaffold.dart';

import 'support/ui_app_harness.dart';

void main() {
  for (final (size, scale, dark) in [
    (const Size(390, 700), 1.0, false),
    (const Size(320, 700), 2.0, true),
  ]) {
    testWidgets(
      'playlist heading uses actual title geometry at ${size.width}',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final songs = [
          for (var i = 0; i < 18; i++)
            Song(
              id: '$i',
              title: '歌曲 $i',
              hashes: AudioHashes(standard: '$i'),
            ),
        ];
        final app = await UiAppHarness.create(songs: songs);
        addTearDown(app.dispose);
        await tester.pumpWidget(
          app.app(
            textScale: scale,
            reduceMotion: dark,
            theme: buildKgTheme(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
          ),
        );
        const name = '傍晚骑行播放列表和城市散步精选';
        app.router.go(
          '/playlist',
          extra: PlaylistTarget.library(
            Playlist(
              localId: 'large-title-stress',
              name: name,
              isPrivate: true,
              isMyFavorite: false,
              isDefaultCollect: false,
              count: songs.length,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bar = find.byType(glass.GlassAppBar);
        final edge = find.ancestor(
          of: bar,
          matching: find.byType(KgScrollEdge),
        );
        final compact = find.descendant(of: bar, matching: find.text(name));
        final large = find.descendant(
          of: find.byType(PlaylistHeader),
          matching: find.text(name),
        );
        final accessible = find.bySemanticsLabel(name);
        final scroller = find
            .descendant(
              of: find.byType(PlaylistSongsView),
              matching: find.byType(Scrollable),
            )
            .first;
        final position = tester.state<ScrollableState>(scroller).position;
        final edgeAtRest = tester.getRect(edge).bottom;
        final titleBottomAtRest = tester.getRect(large).bottom;
        final handoff = titleBottomAtRest - edgeAtRest;
        double titleAlpha() => tester
            .widget<Opacity>(
              find.ancestor(of: compact, matching: find.byType(Opacity)).first,
            )
            .opacity;

        expect(handoff, greaterThan(120));
        expect(titleAlpha(), 0);
        expect(accessible, findsOneWidget);
        expect(
          tester.getSemantics(accessible).flagsCollection.isHeader,
          isTrue,
        );

        position.jumpTo(130);
        await tester.pump();
        expect(tester.widget<KgScrollEdge>(edge).progress, 1);
        expect(
          titleAlpha(),
          0,
          reason: 'The large title has not left the content',
        );
        position.jumpTo(handoff + 34);
        await tester.pump();
        expect(titleAlpha(), 1);
        expect(accessible, findsOneWidget);
        expect(find.text('播放全部').hitTestable(), findsOneWidget);

        position.jumpTo(0);
        await tester.pump();
        expect(titleAlpha(), 0);
        expect(tester.getRect(large).bottom, closeTo(titleBottomAtRest, 1));
        expect(accessible, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
