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
Widget kgGlassArtworkMenu<T>(
  BuildContext context, {
  required List<KgGlassMenuItem<T>> items,
  required Future<void> Function(T) onSelected,
  required double radius,
  required Widget artwork,
  required Widget child,
}) {
  ModalRoute<dynamic>? menuRoute;
  var selected = false;

  Future<void> select(T value) async {
    final route = menuRoute;
    if (route == null || selected) return;
    selected = true;
    // Tap and the library's release-to-select can both reach this callback.
    // Close only if release-to-select didn't already close this same route.
    await Future<void>.value();
    if (route.isCurrent) route.navigator?.pop();
    await route.completed;
    if (context.mounted) await onSelected(value);
  }

  return GlassContextMenu(
    menuWidth: _menuWidth(context),
    rowCorners: BorderRadius.circular(radius),
    previewBorderRadius: radius,
    onOpened: () {
      menuRoute = null;
      selected = false;
    },
    previewBuilder: (previewContext) {
      menuRoute = ModalRoute.of(previewContext);
      return artwork;
    },
    actions: _contextActions(
      items,
      (item) => GlassMenuItem(
        title: item.label,
        subtitle: item.detail,
        icon: item.icon == null ? null : Icon(item.icon),
        enabled: item.enabled,
        isDestructive: item.destructive,
        onTap: () => select(item.value),
      ),
    ),
    child: child,
  );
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
