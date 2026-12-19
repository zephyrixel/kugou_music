typedef SearchRange = ({int start, int end});

/// Display-only ranges over the clean strings of a search row (UTF-16 offsets).
class SearchRowHighlights {
  const SearchRowHighlights({required this.title, required this.subtitle});

  final List<SearchRange> title;
  final List<SearchRange> subtitle;
}

/// The single markup convention produced by the search endpoint. Never parse
/// arbitrary HTML, nor treat escaped angle brackets as a second round of tags.
class SearchEmphasis {
  const SearchEmphasis._(this.text, this.ranges);

  final String text;
  final List<SearchRange> ranges;

  static final _em = RegExp(r'<(/?)em(?:\s*>|$)', caseSensitive: false);
  static final _entity = RegExp(
    r'&(amp|quot|apos|lt|gt|nbsp|#[0-9]{1,8}|#[xX][0-9a-fA-F]{1,6});',
  );

  factory SearchEmphasis.parse(String value) {
    final tokens = _em.allMatches(value).toList(growable: false);
    if (tokens.isEmpty) {
      return SearchEmphasis._(
        value.replaceAllMapped(_entity, _decode),
        const [],
      );
    }

    final openings = <int>[];
    final paired = <int>{};
    for (final (index, token) in tokens.indexed) {
      if (token.group(1)!.isEmpty) {
        openings.add(index);
      } else if (openings.isNotEmpty) {
        paired
          ..add(openings.removeLast())
          ..add(index);
      }
    }

    final plain = StringBuffer();
    final ranges = <SearchRange>[];
    var cursor = 0;
    var depth = 0;

    void appendTo(int end) {
      if (cursor == end) return;
      final start = plain.length;
      plain.write(
        value.substring(cursor, end).replaceAllMapped(_entity, _decode),
      );
      if (depth == 0 || plain.length == start) return;
      final previous = ranges.lastOrNull;
      if (previous?.end == start) ranges.removeLast();
      ranges.add((
        start: previous?.end == start ? previous!.start : start,
        end: plain.length,
      ));
    }

    for (final (index, token) in tokens.indexed) {
      appendTo(token.start);
      if (paired.contains(index)) {
        depth += token.group(1)!.isEmpty ? 1 : -1;
      }
      cursor = token.end;
    }
    appendTo(value.length);
    return SearchEmphasis._(plain.toString(), List.unmodifiable(ranges));
  }

  static String _decode(Match match) => switch (match.group(1)!) {
    'amp' => '&',
    'quot' => '"',
    'apos' => "'",
    'lt' => '<',
    'gt' => '>',
    'nbsp' => '\u00a0',
    final entity => _decodeRune(entity) ?? match.group(0)!,
  };

  static String? _decodeRune(String entity) {
    final hex = entity[1].toLowerCase() == 'x';
    final value = int.tryParse(
      entity.substring(hex ? 2 : 1),
      radix: hex ? 16 : 10,
    );
    if (value == null ||
        value < 0x20 ||
        value > 0x10ffff ||
        (value >= 0x7f && value <= 0x9f) ||
        (value >= 0xd800 && value <= 0xdfff)) {
      return null;
    }
    return String.fromCharCode(value);
  }
}
