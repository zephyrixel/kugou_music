import 'package:flutter/material.dart';
import 'package:kgmusic/core/models/search_emphasis.dart';

/// Keeps normal row layout, truncation and plain accessibility text.
Widget searchMatchLabel(
  String text, {
  required TextStyle style,
  List<SearchRange> matches = const [],
  Color? matchColor,
}) {
  if (matches.isEmpty) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  final spans = <TextSpan>[];
  var offset = 0;
  final matchStyle = TextStyle(fontWeight: FontWeight.w700, color: matchColor);
  for (final range in matches) {
    if (offset < range.start) {
      spans.add(TextSpan(text: text.substring(offset, range.start)));
    }
    spans.add(
      TextSpan(text: text.substring(range.start, range.end), style: matchStyle),
    );
    offset = range.end;
  }
  if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
  return Text.rich(
    TextSpan(children: spans),
    semanticsLabel: text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: style,
  );
}
