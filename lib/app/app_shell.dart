import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind, kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/dock_layout.dart';
import 'package:kgmusic/app/dock_keyboard_transition.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_brand_mark.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  double _travel = 0;

  void _goBranch(int index, {bool fromDock = false}) {
    final chrome = PlaybackInsets.maybeOf(context);
    if (chrome != null &&
        chrome.keyboardVisible &&
        chrome.keyboardChromeVisibility != null) {
      if (fromDock) return;
      FocusManager.instance.primaryFocus?.unfocus();
    }
    chrome?.onMinimizeNavigation?.call(false);
    _travel = 0;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  bool _trackContentScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;
    if (notification is ScrollStartNotification) _travel = 0;
    if (notification is! ScrollUpdateNotification ||
        notification.dragDetails == null ||
        metrics.outOfRange) {
      return false;
    }
    final delta = notification.scrollDelta;
    if (delta == null) return false;
    if ((_travel < 0) != (delta < 0)) _travel = 0;
    _travel += delta;
    final compress = metrics.extentBefore > 36 && _travel > 36;
    final expand = metrics.extentBefore <= 8 || _travel < -24;
    final chrome = PlaybackInsets.maybeOf(context);
    final minimized = chrome?.minimizingNavigation ?? false;
    if ((compress && !minimized) || (expand && minimized)) {
      chrome?.onMinimizeNavigation?.call(compress);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= KgBreakpoints.navigationRail) {
        return _WideShell(
          currentIndex: widget.navigationShell.currentIndex,
          onDestinationSelected: _goBranch,
          child: widget.navigationShell,
        );
      }
      final insets = PlaybackInsets.maybeOf(context);
      final keyboard = PlaybackInsets.keyboardVisibleOf(context);
      final chromeVisibility = insets?.keyboardChromeVisibility;
      return Scaffold(
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _trackContentScroll,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: keyboard && chromeVisibility == null
            ? null
            : DockKeyboardTransition(
                visibility: chromeVisibility ?? 1,
                blocksInput: keyboard,
                reserveHeight: true,
                child: MusicTabBar(
                  selectedIndex: widget.navigationShell.currentIndex,
                  density: insets?.navigationDensity ?? 0,
                  minimized: insets?.minimizingNavigation ?? false,
                  onExpand: () => insets?.onMinimizeNavigation?.call(false),
                  onDestinationSelected: (index) =>
                      _goBranch(index, fromDock: true),
                ),
              ),
      );
    },
  );
}

class MusicTabBar extends StatefulWidget {
  const MusicTabBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.density = 0,
    this.minimized = false,
    this.onExpand,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double density;
  final bool minimized;
  final VoidCallback? onExpand;

  @override
  State<MusicTabBar> createState() => _MusicTabBarState();
}

class _MusicTabBarState extends State<MusicTabBar> {
  static final _tabs = _buildTabs();
  static final _minimizedTabs = _buildTabs(minimized: true);

  static List<GlassTab> _buildTabs({bool minimized = false}) => [
    for (final destination in MusicDestination.values)
      GlassTab(
        icon: Icon(destination.icon),
        activeIcon: Icon(destination.selectedIcon),
        label: destination.label,
        semanticLabel: minimized
            ? '展开导航：${destination.label}'
            : destination.label,
        semanticsIdentifier: 'kg-dock-${destination.name}',
      ),
  ];

  final _pointers = <int>{};
  final _finishingPointers = <int>{};
  _DockPress? _press;

  @override
  void didUpdateWidget(MusicTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minimized != widget.minimized ||
        oldWidget.selectedIndex != widget.selectedIndex) {
      _press = null;
    }
  }

  void _onDown(PointerDownEvent event) {
    final firstPointer = _pointers.isEmpty;
    _pointers.add(event.pointer);
    if (firstPointer && !widget.minimized && event.buttons == kPrimaryButton) {
      _press = _DockPress(event);
    }
  }

  void _onMove(PointerMoveEvent event) {
    final press = _press;
    if (press?.pointer == event.pointer) press!.update(event);
  }

  void _finish(PointerEvent event, {int? tab}) {
    _pointers.remove(event.pointer);
    _finishingPointers.add(event.pointer);
    // The package also reports a selection from tap-down and drag cancellation
    // (including end-of-frame recovery). Those drive optics, not app routes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduleMicrotask(() => _finishingPointers.remove(event.pointer));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
    final press = _press;
    if (press == null || press.pointer != event.pointer) return;
    _press = null;
    press.update(event);
    if (!widget.minimized &&
        !press.vertical &&
        tab != null &&
        (!press.dragging || tab != widget.selectedIndex)) {
      widget.onDestinationSelected(tab);
    }
  }

  void _activateTab(int index) {
    // Native focus/semantics still activate without a raw pointer.
    if (!widget.minimized && _pointers.isEmpty && _finishingPointers.isEmpty) {
      widget.onDestinationSelected(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = DockLayout(context, wide: false, hasTabs: true);
    final direction = Directionality.of(context);
    final colors = KgColors.of(context);
    final accessibility = GlassAccessibilityData.of(context);
    final solid = accessibility.reduceTransparency;
    final accent = MediaQuery.highContrastOf(context)
        ? colors.accentHighContrast
        : solid
        ? colors.accentSecondary
        : colors.accent;
    return Padding(
      padding: layout.margins,
      child: SizedBox(
        height: layout.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final expandedWidth = constraints.maxWidth;
            final removedWidth =
                (expandedWidth - KgNavigation.compactBarWidth).clamp(
                  0.0,
                  double.infinity,
                ) *
                widget.density;
            // The library's start anchor is physical left even when its tabs
            // are RTL. Mirror only the placement; the package mirrors the tabs.
            final origin = Offset(
              direction == TextDirection.rtl ? removedWidth : 0,
              0,
            );
            final hitRect =
                origin & Size(expandedWidth - removedWidth, layout.height);
            return Listener(
              onPointerDown: _onDown,
              onPointerMove: _onMove,
              onPointerUp: (event) {
                int? tab;
                if (hitRect.contains(event.localPosition)) {
                  final x = event.localPosition.dx - hitRect.left;
                  final slot = (x * _tabs.length / hitRect.width).floor();
                  tab = direction == TextDirection.rtl
                      ? _tabs.length - 1 - slot
                      : slot;
                }
                _finish(event, tab: tab);
              },
              onPointerCancel: _finish,
              child: Transform.translate(
                offset: origin,
                child: FocusableActionDetector(
                  // Expanded tabs provide their own keyboard focus regions.
                  enabled: widget.minimized && widget.onExpand != null,
                  includeFocusSemantics: false,
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        widget.onExpand?.call();
                        return null;
                      },
                    ),
                  },
                  child: GlassTabBar.minimizable(
                    tabs: widget.minimized ? _minimizedTabs : _tabs,
                    selectedIndex: widget.selectedIndex,
                    minimized: widget.minimized,
                    onMinimizedTabTap: widget.onExpand,
                    onTabSelected: _activateTab,
                    horizontalPadding: 0,
                    verticalPadding: 0,
                    barHeight: layout.height,
                    minimizedBarHeight: KgNavigation.compactBarWidth,
                    iconSize: 22,
                    iconLabelSpacing: 2,
                    labelFontSize: 10,
                    selectedIconColor: accent,
                    selectedLabelColor: accent,
                    unselectedIconColor: colors.textPrimary,
                    unselectedLabelColor: colors.textPrimary,
                    quality: solid ? GlassQuality.minimal : null,
                    settings: solid
                        ? LiquidGlassSettings(
                            glassColor: colors.elevated,
                            blur: 0,
                          )
                        : null,
                    indicatorColor: solid ? colors.elevatedHigh : null,
                    indicatorLens: solid ? IndicatorLensOptics.disabled : null,
                    indicatorJelly: accessibility.reduceMotion
                        ? IndicatorJellyPhysics.disabled
                        : null,
                    interactionBehavior: accessibility.reduceMotion
                        ? GlassInteractionBehavior.none
                        : GlassInteractionBehavior.full,
                    whitenAtBottom: !solid,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DockPress {
  _DockPress(PointerDownEvent event)
    : pointer = event.pointer,
      origin = event.position,
      slop = event.kind == PointerDeviceKind.mouse ? 4 : 12;

  final int pointer;
  final Offset origin;
  final double slop;
  bool dragging = false;
  bool vertical = false;

  void update(PointerEvent event) {
    if (dragging || vertical) return;
    final delta = event.position - origin;
    if (delta.distance <= slop) return;
    vertical = delta.dy.abs() > delta.dx.abs();
    dragging = !vertical;
  }
}

class _WideShell extends StatelessWidget {
  const _WideShell({
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.child,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            MusicSidebar(
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
            ),
            VerticalDivider(width: 1, color: colors.divider),
            Expanded(
              // The nested route blocks semantics behind its own content,
              // but the adjacent sidebar is not behind that navigator.
              child: Semantics(container: true, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wide-window companion to the floating phone dock. Navigation stays in a
/// dedicated panel; selection uses ink and an inset row rather than a second
/// floating glass surface.
class MusicSidebar extends StatelessWidget {
  const MusicSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final labelStyle = Theme.of(context).textTheme.bodyLarge;
    return SizedBox(
      width: KgNavigation.railWidthOf(context),
      height: double.infinity,
      child: ColoredBox(
        color: colors.surface,
        child: FocusTraversalGroup(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 18, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
                  child: Row(
                    children: [
                      const KgBrandMark(size: 26),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'KGMusic',
                          style: labelStyle?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final destination in MusicDestination.values)
                  _SidebarDestination(
                    destination: destination,
                    selected: selectedIndex == destination.index,
                    onTap: () => onDestinationSelected(destination.index),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarDestination extends StatelessWidget {
  const _SidebarDestination({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  static const _shape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(KgRadii.medium)),
  );

  final MusicDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final contrast = MediaQuery.highContrastOf(context);
    final accent = contrast ? colors.accentHighContrast : colors.accent;
    final foreground = selected ? accent : colors.textPrimary;
    final labelColor = selected && !contrast
        ? colors.accentSecondary
        : foreground;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: selected ? colors.selected : null,
        shape: selected && contrast
            ? _shape.copyWith(side: BorderSide(color: accent))
            : _shape,
      ),
      child: GlassButton.custom(
        key: ValueKey(destination),
        label: destination.label,
        isSelected: selected,
        onTap: onTap,
        style: GlassButtonStyle.transparent,
        shape: const LiquidRoundedSuperellipse(borderRadius: KgRadii.medium),
        interactionScale: 1,
        stretch: 0,
        persistPressOnDrag: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 20,
                  color: foreground,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    destination.label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: labelColor,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
