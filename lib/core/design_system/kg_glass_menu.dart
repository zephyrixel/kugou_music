import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Data for a single native-style action. Unavailable choices stay visible.
class KgGlassMenuItem<T> {
  const KgGlassMenuItem({
    required this.value,
    required this.label,
    this.detail,
    this.icon,
    this.enabled = true,
    this.destructive = false,
    this.startsGroup = false,
  });

  final T value;
  final String label;
  final String? detail;
  final IconData? icon;
  final bool enabled;
  final bool destructive;
  final bool startsGroup;
}

/// A contact-anchored menu for row long-press and secondary click.
Future<T?> showKgGlassMenu<T>(
  BuildContext context, {
  required List<KgGlassMenuItem<T>> items,
  required Rect globalAnchor,
}) async {
  if (items.isEmpty) return null;

  // The library pops its own route before dispatching the selected action.
  // Don't open an action's follow-up route while the return morph is running.
  final routeKey = GlobalKey();
  T? selection;
  ModalRoute<void>? menuRoute;
  await showGlassContextMenu<void>(
    context: context,
    targetRect: globalAnchor,
    routeStaticKey: routeKey,
    menuWidth: _menuWidth(context),
    actions: _contextActions(
      items,
      (item) => _contextAction(item, () {
        selection = item.value;
        final routeContext = routeKey.currentContext;
        if (routeContext != null) menuRoute = ModalRoute.of(routeContext);
      }),
    ),
  );
  await menuRoute?.completed;
  return selection;
}

/// Lift the artwork itself rather than growing a control inside a viewport.
class KgGlassArtworkMenu<T> extends StatefulWidget {
  const KgGlassArtworkMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.radius,
    required this.artwork,
    required this.child,
  });

  final List<KgGlassMenuItem<T>> items;
  final Future<void> Function(T) onSelected;
  final double radius;
  final Widget artwork;
  final Widget child;

  @override
  State<KgGlassArtworkMenu<T>> createState() => _KgGlassArtworkMenuState<T>();
}

class _KgGlassArtworkMenuState<T> extends State<KgGlassArtworkMenu<T>> {
  final _originHidden = ValueNotifier(false);
  ModalRoute<dynamic>? _menuRoute;
  bool _selected = false;

  void _onOpened() {
    _detachRoute();
    _selected = false;
    _originHidden.value = true;
  }

  void _captureRoute(BuildContext context) {
    final route = ModalRoute.of(context);
    if (_menuRoute == null && route != null && _originHidden.value) {
      _menuRoute = route;
      route.animation?.addStatusListener(_onMotionEnded);
      unawaited(
        route.completed.then((_) {
          if (!mounted || _menuRoute != route) return;
          _detachRoute();
          _originHidden.value = false;
        }),
      );
    }
  }

  void _onMotionEnded(AnimationStatus status) {
    // Restore in the same frame that Navigator removes the return overlay.
    // Route.completed comes after overlay unmount; waiting for that Future
    // to repaint the origin would leave a blank frame.
    if (status == AnimationStatus.dismissed) _originHidden.value = false;
  }

  void _onPopped() {
    // A route cancelled before its first build never captures its animation.
    if (_menuRoute == null) _originHidden.value = false;
  }

  void _detachRoute() {
    _menuRoute?.animation?.removeStatusListener(_onMotionEnded);
    _menuRoute = null;
  }

  Future<void> _select(T value) async {
    final route = _menuRoute;
    if (route == null || _selected) return;
    _selected = true;
    final onSelected = widget.onSelected;
    // Tap and the library's release-to-select can both reach this callback.
    // Close only if release-to-select didn't already close this same route.
    await Future<void>.value();
    if (route.isCurrent) route.navigator?.pop();
    await route.completed;
    if (mounted) await onSelected(value);
  }

  @override
  void dispose() {
    _detachRoute();
    _originHidden.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final origin = ModalRoute.of(context);
    final artwork = widget.artwork;
    final child = widget.child;
    final typography = CupertinoTheme.of(context).textTheme.textStyle;
    final foreground = CupertinoDynamicColor.resolve(
      typography.color ??
          (GlassTheme.brightnessOf(context) == Brightness.dark
              ? CupertinoColors.white
              : CupertinoColors.black),
      context,
    );
    final destructive = CupertinoDynamicColor.resolve(
      CupertinoColors.destructiveRed,
      context,
    );
    return GlassContextMenu(
      menuWidth: _menuWidth(context),
      rowCorners: BorderRadius.circular(widget.radius),
      previewBorderRadius: widget.radius,
      onOpened: _onOpened,
      onDismissed: _onPopped,
      previewBuilder: (context) {
        if (mounted) _captureRoute(context);
        return artwork;
      },
      actions: _contextActions(widget.items, (item) {
        // The root context-menu route preserves CupertinoTheme, not the
        // page's DefaultTextStyle. Keep native menu metrics and use a
        // complete style instead of inheriting MaterialApp's error style.
        final color = item.destructive
            ? destructive
            : foreground.withValues(alpha: 0.9);
        final titleStyle = TextStyle(
          inherit: false,
          color: color,
          fontSize: 17,
          fontWeight: FontWeight.w400,
          fontFamily: typography.fontFamily,
          decoration: TextDecoration.none,
        );
        return GlassMenuItem(
          title: item.label,
          subtitle: item.detail,
          titleStyle: titleStyle,
          subtitleStyle: titleStyle.copyWith(
            color: color.withValues(alpha: 0.6),
            fontSize: 13,
          ),
          icon: item.icon == null ? null : Icon(item.icon),
          enabled: item.enabled,
          isDestructive: item.destructive,
          onTap: () => _select(item.value),
        );
      }),
      child: Builder(
        builder: (context) {
          // The package uses child both in the original slot and inside the
          // morphing overlay. Keep only the original slot hidden on return.
          if (ModalRoute.of(context) != origin) return child;
          return ValueListenableBuilder(
            valueListenable: _originHidden,
            child: child,
            builder: (context, hidden, child) => IgnorePointer(
              ignoring: hidden,
              child: Opacity(opacity: hidden ? 0 : 1, child: child),
            ),
          );
        },
      ),
    );
  }
}

List<Widget> _contextActions<T>(
  List<KgGlassMenuItem<T>> items,
  Widget Function(KgGlassMenuItem<T>) build,
) => [
  for (var i = 0; i < items.length; i++) ...[
    if (i > 0 && items[i].startsGroup) const GlassMenuDivider(height: 8),
    build(items[i]),
  ],
];

Widget _contextAction<T>(KgGlassMenuItem<T> item, VoidCallback select) =>
    GlassContextMenuAction(
      enabled: item.enabled,
      isDestructive: item.destructive,
      icon: item.icon == null ? null : Icon(item.icon),
      onPressed: select,
      height: item.detail == null ? 44 : 54,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (item.detail case final detail?)
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
        ],
      ),
    );

double _menuWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width - 24).clamp(0, 276).toDouble();

/// Root-overlay library menu; the adapter only supplies selection and focus.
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
    this.triggerStyle = GlassButtonStyle.transparent,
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
  final GlassButtonStyle triggerStyle;

  @override
  State<KgGlassMenuButton<T>> createState() => _KgGlassMenuButtonState<T>();
}

class _KgGlassMenuButtonState<T> extends State<KgGlassMenuButton<T>> {
  final _menu = GlassMenuController();
  final _triggerFocus = FocusNode();
  bool _showing = false;
  bool _restoreFocus = false;
  KgGlassMenuItem<T>? _pending;

  @override
  void dispose() {
    _triggerFocus.dispose();
    super.dispose();
  }

  void _open() {
    if (_showing) return;
    _restoreFocus = _triggerFocus.hasFocus;
    _menu.open();
    if (_menu.isOpen) setState(() => _showing = true);
  }

  Future<void> _afterClose() async {
    while (mounted && _menu.isOpen) {
      await SchedulerBinding.instance.endOfFrame;
    }
    if (!mounted || !_showing) return;
    final selection = _pending;
    _pending = null;
    setState(() => _showing = false);
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    if (_restoreFocus && widget.enabled) _triggerFocus.requestFocus();
    if (selection != null) widget.onSelected?.call(selection.value);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.itemBuilder(context);
    final enabled = widget.enabled && items.isNotEmpty;
    final padding =
        widget.padding ??
        (widget.child == null ? const EdgeInsets.all(8) : EdgeInsets.zero);
    return PopScope(
      canPop: !_showing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showing) _menu.close();
      },
      child: GlassMenu(
        controller: _menu,
        autoAdjustToScreen: true,
        useRootOverlay: true,
        onClose: _afterClose,
        menuWidth: _menuWidth(context),
        menuSemanticLabel: '操作菜单',
        triggerBuilder: (context, _) => Tooltip(
          message: widget.tooltip,
          excludeFromSemantics: true,
          child: GlassButton.custom(
            focusNode: _triggerFocus,
            enabled: enabled,
            width: widget.child == null ? 48 : null,
            height: widget.child == null ? 48 : null,
            onTap: _open,
            label: widget.tooltip,
            style: widget.triggerStyle,
            shape: widget.child == null
                ? const LiquidOval()
                : const LiquidRoundedSuperellipse(borderRadius: 1000),
            child: Padding(
              padding: padding,
              child:
                  widget.child ??
                  IconTheme.merge(
                    data: IconThemeData(size: widget.iconSize ?? 24),
                    child: widget.icon ?? const Icon(CupertinoIcons.ellipsis),
                  ),
            ),
          ),
        ),
        items: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0 && items[i].startsGroup)
              const GlassMenuDivider(height: 8),
            _menuItem(items[i]),
          ],
        ],
      ),
    );
  }

  GlassMenuItem _menuItem(KgGlassMenuItem<T> item) {
    final selected = item.value == widget.initialValue;
    return GlassMenuItem(
      title: item.label,
      subtitle: item.detail,
      enabled: item.enabled,
      isDestructive: item.destructive,
      icon: item.icon == null ? null : Icon(item.icon),
      height: item.detail == null ? 44 : 54,
      semanticsSelected: selected,
      trailing: selected
          ? const Icon(CupertinoIcons.check_mark, size: 16)
          : null,
      onTap: () => _pending = item,
    );
  }
}
