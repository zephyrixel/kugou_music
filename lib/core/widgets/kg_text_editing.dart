import 'package:flutter/cupertino.dart'
    show
        CupertinoAdaptiveTextSelectionToolbar,
        cupertinoDesktopTextSelectionHandleControls,
        cupertinoTextSelectionHandleControls;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart';

/// The toolbar's buttons come from the same EditableText instance, so paste,
/// selection rules and accessibility aren't reimplemented by the skin.
Widget kgTextSelectionToolbar(
  BuildContext context,
  EditableTextState editable,
) => CupertinoAdaptiveTextSelectionToolbar.editableText(
  editableTextState: editable,
);

TextSelectionControls get kgTextSelectionControls =>
    switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.iOS => cupertinoTextSelectionHandleControls,
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.macOS => cupertinoDesktopTextSelectionHandleControls,
    };
