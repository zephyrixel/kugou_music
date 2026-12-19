import 'package:kgmusic/core/models/search_emphasis.dart';
import 'package:kgmusic/core/models/song.dart';

typedef SearchSongHit = ({Song song, SearchRowHighlights? highlights});

class SearchPage {
  const SearchPage({
    required this.songs,
    required this.page,
    required this.pageSize,
    this.total,
  }) : _hits = null;

  SearchPage.fromHits({
    required List<SearchSongHit> hits,
    required this.page,
    required this.pageSize,
    this.total,
  }) : _hits = List.unmodifiable(hits),
       songs = List.unmodifiable(hits.map((hit) => hit.song));

  final List<SearchSongHit>? _hits;
  List<SearchSongHit> get hits =>
      _hits ?? [for (final song in songs) (song: song, highlights: null)];

  final List<Song> songs;
  final int page;
  final int pageSize;
  final int? total;
}
