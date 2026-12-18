import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

Future<T?> showKgModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool task = false,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: task || isScrollControlled,
  isDismissible: !task,
  enableDrag: !task,
  useSafeArea: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  clipBehavior: Clip.none,
  sheetAnimationStyle: AnimationStyle(
    duration: KgMotion.resolve(context, KgMotion.sheetEnter),
    reverseDuration: KgMotion.resolve(context, KgMotion.sheetExit),
    curve: KgMotion.emphasized,
    reverseCurve: KgMotion.standard,
  ),
  builder: (context) => Padding(
    // The route doesn't resize its content for the keyboard like Scaffold.
    padding: EdgeInsets.only(
      bottom: task ? MediaQuery.viewInsetsOf(context).bottom : 0,
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: LayoutBuilder(
        builder: (context, constraints) => KgGlass(
          // Scale the broad continuous corner with the floating sheet, not
          // with tiny controls; keep compact task forms and desktop bounded.
          radius: task
              ? 28
              : (constraints.maxWidth * 0.135).clamp(28.0, 56.0).toDouble(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!task)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: KgColors.of(
                        context,
                      ).textMuted.withValues(alpha: 0.46),
                    ),
                    child: const SizedBox(width: 34, height: 4),
                  ),
                ),
              Flexible(child: Builder(builder: builder)),
            ],
          ),
        ),
      ),
    ),
  ),
);

/// Retains DialogRoute's safe area, focus traversal and barrier semantics.
Future<T?> showKgDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push<T>(
    _KgDialogRoute<T>(
      context: context,
      builder: builder,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      duration: KgMotion.resolve(context, KgMotion.dialogEnter),
      reverseDuration: KgMotion.resolve(context, KgMotion.dialogExit),
    ),
  );
}

class _KgDialogRoute<T> extends DialogRoute<T> {
  _KgDialogRoute({
    required super.context,
    required super.builder,
    required super.themes,
    required Duration duration,
    required this.reverseDuration,
  }) : super(
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
         animationStyle: AnimationStyle(duration: duration),
       );

  final Duration reverseDuration;

  @override
  Duration get reverseTransitionDuration => reverseDuration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final progress = animation.drive(CurveTween(curve: KgMotion.standard));
    return FadeTransition(
      opacity: progress,
      child: ScaleTransition(
        scale: Tween(begin: 0.96, end: 1.0).animate(progress),
        child: child,
      ),
    );
  }
}
