import 'package:kgmusic/core/models/search_page.dart';
import 'package:kgmusic/core/models/song.dart';

/// A prepared download batch is immutable. Do not hand it the screen's paging
/// window or treat a short/contradictory response as a successful whole list.
Future<List<Song>> collectDownloadPlaylist(
  Future<SearchPage> Function(int page, int pageSize) fetch, {
  int pageSize = 50,
}) async {
  final result = <String, Song>{};
  final signatures = <String>{};
  int? effectiveSize;
  int? total;
  var count = 0;
  for (var page = 1; page <= 1000; page++) {
    final data = await fetch(page, effectiveSize ?? pageSize);
    if (data.page != page ||
        data.pageSize < 1 ||
        data.pageSize > pageSize ||
        effectiveSize != null && data.pageSize != effectiveSize ||
        data.songs.length > data.pageSize ||
        data.total != null && total != null && data.total != total) {
      throw const FormatException('歌单分页发生变化');
    }
    effectiveSize ??= data.pageSize;
    total ??= data.total;
    count += data.songs.length;
    if (data.songs.isNotEmpty &&
        !signatures.add(data.songs.map((song) => song.id).join('\u0000'))) {
      throw const FormatException('歌单分页重复');
    }
    for (final song in data.songs) {
      result.putIfAbsent(song.id, () => song);
    }
    if (total != null) {
      if (count > total || count < total && data.songs.length < effectiveSize) {
        throw const FormatException('歌单分页不完整');
      }
      if (count == total) return List.unmodifiable(result.values);
    } else if (data.songs.length < effectiveSize) {
      return List.unmodifiable(result.values);
    }
  }
  throw const FormatException('歌单分页超过安全上限');
}
