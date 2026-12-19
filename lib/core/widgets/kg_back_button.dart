import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

/// App-bar back affordance; Android's native system Back is left untouched.
class KgBackButton extends StatelessWidget {
  const KgBackButton({super.key});

  static Widget? forRoute(BuildContext context) =>
      ModalRoute.of(context)?.impliesAppBarDismissal == true
      ? const KgBackButton()
      : null;

  @override
  Widget build(BuildContext context) => KgGlassAction.icon(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.maybePop(context),
    icon: Icon(
      Directionality.of(context) == TextDirection.rtl
          ? CupertinoIcons.chevron_right
          : CupertinoIcons.chevron_left,
      size: 20,
    ),
  );
}
