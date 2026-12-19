import 'package:kgmusic/core/models/playlist.dart';
import 'package:kgmusic/core/models/search_emphasis.dart';
import 'package:kgmusic/core/models/search_page.dart';
import 'package:kgmusic/core/models/song.dart';

/// Normalize after the remote/cache branch has converged. Only search
/// responses are marked up; ordinary playlist and library titles are literal.
SearchPage cleanSongSearchPage(SearchPage page) => SearchPage.fromHits(
  hits: page.songs.map(parseSongSearchHit).toList(growable: false),
  page: page.page,
  pageSize: page.pageSize,
  total: page.total,
);

SearchSongHit parseSongSearchHit(Song song) {
  final title = SearchEmphasis.parse(song.title);
  final artist = SearchEmphasis.parse(song.artist ?? '');
  final album = SearchEmphasis.parse(song.album ?? '');
  final clean = song.copyWith(
    title: title.text,
    needsCanonicalMetadata: true,
    artist: song.artist == null ? null : artist.text,
    album: song.album == null ? null : album.text,
  );
  final albumStart = clean.artistLabel.length + ' · '.length;
  return (
    song: clean,
    highlights: SearchRowHighlights(
      title: title.ranges,
      subtitle: [
        if (artist.text.trim().isNotEmpty) ...artist.ranges,
        for (final range in album.ranges)
          (start: albumStart + range.start, end: albumStart + range.end),
      ],
    ),
  );
}

PlaylistSearchPage cleanPlaylistSearchPage(PlaylistSearchPage page) =>
    PlaylistSearchPage(
      items: page.items.map(_cleanPlaylist).toList(growable: false),
      page: page.page,
      pageSize: page.pageSize,
      total: page.total,
    );

PlaylistSearchHit _cleanPlaylist(PlaylistSearchHit hit) {
  final title = SearchEmphasis.parse(hit.name);
  final creator = SearchEmphasis.parse(hit.creatorName ?? '');
  String? clean(String? value) =>
      value == null ? null : SearchEmphasis.parse(value).text;
  return PlaylistSearchHit(
    name: title.text,
    specialId: hit.specialId,
    globalCollectionId: hit.globalCollectionId,
    intro: clean(hit.intro),
    artworkUrl: hit.artworkUrl,
    songCount: hit.songCount,
    playCount: hit.playCount,
    collectCount: hit.collectCount,
    creatorName: hit.creatorName == null ? null : creator.text,
    creatorUserId: hit.creatorUserId,
    tags: clean(hit.tags),
    highlights: SearchRowHighlights(
      title: title.ranges,
      subtitle: creator.ranges,
    ),
  );
}
