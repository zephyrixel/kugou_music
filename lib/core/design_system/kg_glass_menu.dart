import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';

/// Data for a single native-style action. Unavailable choices stay visible.
class KgGlassMenuItem<T> {
  const KgGlassMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
    this.destructive = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
  final bool destructive;
}

/// Open from a control or from a small physical contact rect on a list row.
Future<T?> showKgGlassMenu<T>(
  BuildContext context, {
  required List<KgGlassMenuItem<T>> items,
  T? initialValue,
  Rect? globalAnchor,
  Widget? anchorGlyph,
}) async {
  if (items.isEmpty) return null;
  final navigator = Navigator.of(context, rootNavigator: true);
  final overlay = navigator.overlay!.context.findRenderObject() as RenderBox;
  final target = context.findRenderObject() as RenderBox;
  final anchor = globalAnchor == null
      ? target.localToGlobal(Offset.zero, ancestor: overlay) & target.size
      : overlay.globalToLocal(globalAnchor.topLeft) & globalAnchor.size;
  final route = _KgGlassMenuRoute<T>(
    anchor: anchor,
    asContact: globalAnchor != null,
    anchorGlyph: anchorGlyph,
    items: items,
    initialValue: initialValue,
    reduceMotion: MediaQuery.disableAnimationsOf(context),
    themes: InheritedTheme.capture(from: context, to: navigator.context),
  );
  final result = await navigator.push<T>(route);
  await route.completed;
  return result;
}

/// An anchored menu that grows out of the tapped control rather than
/// presenting a disconnected Material rectangle. PopupRoute still owns the
/// barrier, focus stack, semantics, and back-button behavior.
class KgGlassMenuButton<T> extends StatefulWidget {
  const KgGlassMenuButton({
    super.key,
    required this.tooltip,
    required this.itemBuilder,
    this.onSelected,
    this.initialValue,
    this.enabled = true,
    this.icon,
    this.child,
    this.padding,
    this.iconSize,
  }) : assert(icon == null || child == null);

  final String tooltip;
  final List<KgGlassMenuItem<T>> Function(BuildContext context) itemBuilder;
  final ValueChanged<T>? onSelected;
  final T? initialValue;
  final bool enabled;
  final Widget? icon;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final double? iconSize;

  @override
  State<KgGlassMenuButton<T>> createState() => _KgGlassMenuButtonState<T>();
}

class _KgGlassMenuButtonState<T> extends State<KgGlassMenuButton<T>> {
  bool _open = false;

  Future<void> _show() async {
    if (_open || !widget.enabled) return;
    final items = widget.itemBuilder(context);
    if (items.isEmpty) return;
    final ownsGlyph =
        widget.child == null && !MediaQuery.disableAnimationsOf(context);
    final glyph = ownsGlyph
        ? IconTheme(
            data: IconTheme.of(context).copyWith(
              size: widget.iconSize ?? 24,
              color:
                  IconTheme.of(context).color ??
                  KgColors.of(context).textPrimary,
            ),
            child: widget.icon ?? const Icon(Icons.more_horiz_rounded),
          )
        : null;
    setState(() => _open = true);
    try {
      final result = await showKgGlassMenu<T>(
        context,
        items: items,
        initialValue: widget.initialValue,
        anchorGlyph: glyph,
      );
      if (mounted && result != null) widget.onSelected?.call(result);
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child == null
      ? IconButton(
          tooltip: widget.tooltip,
          padding: widget.padding,
          iconSize: widget.iconSize,
          onPressed: widget.enabled ? _show : null,
          icon: Opacity(
            opacity: _open && !MediaQuery.disableAnimationsOf(context) ? 0 : 1,
            child: widget.icon ?? const Icon(Icons.more_horiz_rounded),
          ),
        )
      : Tooltip(
          message: widget.tooltip,
          child: InkWell(
            onTap: widget.enabled ? _show : null,
            customBorder: const StadiumBorder(),
            child: widget.child,
          ),
        );
}

class _KgGlassMenuRoute<T> extends PopupRoute<T> {
  _KgGlassMenuRoute({
    required this.anchor,
    required this.asContact,
    this.anchorGlyph,
    required this.items,
    required this.initialValue,
    required this.reduceMotion,
    required this.themes,
  }) : super(
         requestFocus: true,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
       );

  final Rect anchor;
  final bool asContact;
  final Widget? anchorGlyph;
  final List<KgGlassMenuItem<T>> items;
  final T? initialValue;
  final bool reduceMotion;
  final CapturedThemes themes;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => '关闭菜单';

  @override
  Color? get barrierColor => null;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 285);

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 205);

  @override
  Simulation? createSimulation({required bool forward}) {
    if (reduceMotion) return null;
    final current = controller!;
    // On mid-entrance dismissal, preserve the instantaneous opening velocity.
    // The menu coasts one or two frames before turning instead of snapping.
    final rate = asContact ? 25.0 : 23.0;
    return SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: rate * rate),
      current.value,
      forward ? 1 : 0,
      current.velocity.clamp(-8, 8),
      tolerance: const Tolerance(distance: 0.0005, velocity: 0.01),
      snapToEnd: true,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => themes.wrap(
    _AnchoredGlassMenu<T>(
      animation: animation,
      anchor: anchor,
      asContact: asContact,
      anchorGlyph: anchorGlyph,
      items: items,
      initialValue: initialValue,
    ),
  );
}

class _AnchoredGlassMenu<T> extends StatelessWidget {
  const _AnchoredGlassMenu({
    required this.animation,
    required this.anchor,
    required this.asContact,
    this.anchorGlyph,
    required this.items,
    required this.initialValue,
  });

  final Animation<double> animation;
  final Rect anchor;
  final bool asContact;
  final Widget? anchorGlyph;
  final List<KgGlassMenuItem<T>> items;
  final T? initialValue;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final safe = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, constraints) {
        const inset = 10.0;
        final usable = Rect.fromLTRB(
          safe.left + inset,
          safe.top + inset,
          math.max(
            safe.left + inset + 1,
            constraints.maxWidth - safe.right - inset,
          ),
          math.max(
            safe.top + inset + 1,
            constraints.maxHeight - math.max(safe.bottom, keyboard) - inset,
          ),
        );
        final textRatio = MediaQuery.textScalerOf(context).scale(14) / 14;
        final width = math.min(
          usable.width,
          (206 * textRatio).clamp(206.0, 300.0),
        );
        final style = Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(fontSize: 15, height: 1.15);
        final rowHeights = [
          for (final item in items)
            _measureRow(
              context,
              item,
              width,
              style,
              showSelection: initialValue != null,
            ),
        ];
        final height = math.min(
          usable.height,
          12.0 + rowHeights.fold<double>(0, (sum, item) => sum + item),
        );
        final below =
            anchor.top + height <= usable.bottom ||
            usable.bottom - anchor.center.dy >= anchor.center.dy - usable.top;
        final left = (rtl ? anchor.left : anchor.right - width).clamp(
          usable.left,
          usable.right - width,
        );
        final top = (below ? anchor.top : anchor.bottom - height).clamp(
          usable.top,
          usable.bottom - height,
        );
        final target = Rect.fromLTWH(left, top, width, height);
        final anchorWidth = math.min(anchor.width, usable.width);
        final anchorHeight = math.min(anchor.height, usable.height);
        final initial = Rect.fromLTWH(
          anchor.left.clamp(usable.left, usable.right - anchorWidth),
          anchor.top.clamp(usable.top, usable.bottom - anchorHeight),
          anchorWidth,
          anchorHeight,
        );
        final alignment = Alignment(rtl ? -1 : 1, below ? -1 : 1);
        final selected = initialValue != null
            ? items.indexWhere(
                (item) => item.value == initialValue && item.enabled,
              )
            : -1;
        final firstEnabled = items.indexWhere((item) => item.enabled);
        final autoFocus = selected >= 0 ? selected : firstEnabled;
        final list = CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                FocusManager.instance.primaryFocus?.nextFocus(),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                FocusManager.instance.primaryFocus?.previousFocus(),
          },
          child: Semantics(
            role: ui.SemanticsRole.menu,
            explicitChildNodes: true,
            child: FocusTraversalGroup(
              child: ListView(
                primary: false,
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  for (var index = 0; index < items.length; index++)
                    SizedBox(
                      height: rowHeights[index],
                      child: _buildRow(
                        context,
                        items[index],
                        colors,
                        style,
                        autofocus: autoFocus == index,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        return AnimatedBuilder(
          animation: animation,
          child: list,
          builder: (context, child) {
            final progress = animation.value.clamp(0.0, 1.0);
            // A small contact first lifts, then becomes a menu. A button begins
            // with its own material and expands along its attachment edge.
            final widthT = asContact
                ? const Interval(0.06, 1).transform(progress)
                : progress;
            final heightT = Interval(
              asContact ? 0.20 : 0.11,
              1,
            ).transform(progress);
            final vertical = Rect.lerp(initial, target, heightT)!;
            final horizontal = Rect.lerp(initial, target, widthT)!;
            final rect = Rect.fromLTWH(
              horizontal.left,
              vertical.top,
              horizontal.width,
              vertical.height,
            );
            final radius = ui.lerpDouble(
              initial.shortestSide * 0.5,
              18,
              Curves.easeOut.transform(progress),
            )!;
            final opacity = const Interval(
              0.37,
              0.88,
              curve: Curves.easeOut,
            ).transform(progress);
            final acceptsInput =
                animation.status != AnimationStatus.reverse && progress >= 0.72;
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  child: KgGlass(
                    key: const ValueKey('glass-popup-bubble'),
                    radius: radius,
                    role: KgGlassRole.menu,
                    interactive: true,
                    child: ExcludeSemantics(
                      excluding: !acceptsInput,
                      child: IgnorePointer(
                        ignoring: !acceptsInput,
                        child: OverflowBox(
                          alignment: alignment,
                          minWidth: width,
                          maxWidth: width,
                          minHeight: height,
                          maxHeight: height,
                          child: Opacity(opacity: opacity, child: child),
                        ),
                      ),
                    ),
                  ),
                ),
                if (anchorGlyph case final glyph? when progress < 0.55)
                  Positioned.fromRect(
                    rect: initial.shift(
                      (rect.center - initial.center) * (progress * 0.25),
                    ),
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity:
                              1 -
                              const Interval(0.10, 0.55).transform(progress),
                          child: Center(child: glyph),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  double _measureRow(
    BuildContext context,
    KgGlassMenuItem<T> item,
    double width,
    TextStyle style, {
    required bool showSelection,
  }) {
    final amount =
        width - 28 - (item.icon == null ? 0 : 29) - (showSelection ? 24 : 0);
    final painter = TextPainter(
      text: TextSpan(text: item.label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(amount, 1));
    final height = math.max(48.0, painter.height + 16);
    painter.dispose();
    return height;
  }

  Widget _buildRow(
    BuildContext context,
    KgGlassMenuItem<T> item,
    KgColors colors,
    TextStyle style, {
    required bool autofocus,
  }) {
    final selected = initialValue != null && item.value == initialValue;
    final foreground = !item.enabled
        ? colors.disabled
        : item.destructive
        ? colors.error
        : colors.textPrimary;
    void select() {
      if (ModalRoute.isCurrentOf(context) ?? false) {
        Navigator.of(context).pop<T>(item.value);
      }
    }

    return Semantics(
      role: ui.SemanticsRole.menuItem,
      enabled: item.enabled,
      selected: initialValue != null ? selected : null,
      onTap: item.enabled ? select : null,
      child: InkWell(
        autofocus: autofocus,
        excludeFromSemantics: true,
        onTap: item.enabled ? select : null,
        overlayColor: WidgetStatePropertyAll(colors.pressed),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              if (item.icon case final icon?) ...[
                Icon(icon, size: 19, color: foreground),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  item.label,
                  style: style.copyWith(color: foreground),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (initialValue != null)
                SizedBox(
                  width: 24,
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: colors.accent,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
