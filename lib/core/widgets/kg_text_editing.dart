import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

/// Let the library own control typography except for the app's font families.
TextStyle kgTextFieldTypeface(BuildContext context) {
  final body =
      Theme.of(context).textTheme.bodyLarge ??
      DefaultTextStyle.of(context).style;
  return TextStyle(
    fontFamily: body.fontFamily,
    fontFamilyFallback: body.fontFamilyFallback,
  );
}
