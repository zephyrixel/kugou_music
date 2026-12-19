import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Future<T?> showKgModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool task = false,
}) => GlassModalSheet.show<T>(
  context: context,
  useRootNavigator: true,
  fullSize: task || isScrollControlled ? 0.94 : 0.54,
  detents: const {GlassSheetDetent.fitted},
  isDismissible: !task,
  dismissible: !task,
  showDragIndicator: !task,
  horizontalMargin: 10,
  bottomMargin: 8,
  builder: (context) => Material(
    type: MaterialType.transparency,
    child: Padding(
      // The modal surface owns the route; task contents reserve space for IME.
      padding: EdgeInsets.only(
        bottom: task ? MediaQuery.viewInsetsOf(context).bottom : 0,
      ),
      child: Builder(builder: builder),
    ),
  ),
);
