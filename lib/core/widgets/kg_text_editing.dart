import 'package:flutter/cupertino.dart'
    show
        cupertinoDesktopTextSelectionHandleControls,
        cupertinoTextSelectionHandleControls;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';

TextSelectionControls get kgTextSelectionControls =>
    switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.iOS => cupertinoTextSelectionHandleControls,
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.macOS => cupertinoDesktopTextSelectionHandleControls,
    };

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
