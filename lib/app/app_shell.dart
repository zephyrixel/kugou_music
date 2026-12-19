import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/dock_layout.dart';
import 'package:kgmusic/app/dock_keyboard_transition.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_brand_mark.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';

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
    this.onExpand,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double density;
  final VoidCallback? onExpand;

  @override
  State<MusicTabBar> createState() => _MusicTabBarState();
}

class _MusicTabBarState extends State<MusicTabBar> {
  final _focusedSlot = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _focusedSlot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.selectedIndex;
    final density = widget.density;
    final colors = KgColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final solid = highContrast || KgGlassSettings.solidOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = highContrast
        ? colors.accentHighContrast
        : solid && !dark
        ? colors.accentSecondary
        : colors.accent;
    final lensFill = solid
        ? (dark ? const Color(0xFF171719) : const Color(0xFFE8E8ED))
        : Colors.black.withValues(alpha: dark ? 0.32 : 0.07);
    final compactActive = density >= 0.54;
    Widget label(MusicDestination destination, Color color) => _TabLabel(
      destination: destination,
      selected: selectedIndex == destination.index,
      color: color,
    );
    final content = Row(
      children: [
        for (final destination in MusicDestination.values)
          Expanded(
            child: _DockTabControl(
              label: destination.label,
              selected: selectedIndex == destination.index,
              onActivate: () => widget.onDestinationSelected(destination.index),
              onHighlight: (visible) {
                final index = destination.index;
                if (visible) {
                  _focusedSlot.value = index;
                } else if (_focusedSlot.value == index) {
                  _focusedSlot.value = null;
                }
              },
              child: label(destination, colors.textPrimary),
            ),
          ),
      ],
    );
    final layout = DockLayout(context, wide: false, hasTabs: true);
    return Padding(
      padding: layout.margins,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final expanded = constraints.maxWidth;
          final width =
              expanded + (KgNavigation.compactBarWidth - expanded) * density;
          final compactOpacity = const Interval(0.32, 0.84).transform(density);
          final fullOpacity = 1 - const Interval(0.18, 0.66).transform(density);
          Widget face(double opacity, bool active, Widget child) => Offstage(
            offstage: opacity == 0,
            child: ExcludeSemantics(
              excluding: !active,
              child: ExcludeFocus(
                excluding: !active,
                child: IgnorePointer(
                  ignoring: !active,
                  child: Opacity(opacity: opacity, child: child),
                ),
              ),
            ),
          );
          return Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: SizedBox(
              width: width,
              height: layout.height,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  KgLiquidSelection(
                    selectedIndex: selectedIndex,
                    labels: FocusTraversalGroup(child: content),
                    solid: solid,
                    accentInk: (
                      color: accent,
                      child: Row(
                        children: [
                          for (final destination in MusicDestination.values)
                            Expanded(child: label(destination, accent)),
                        ],
                      ),
                    ),
                    count: MusicDestination.values.length,
                    active: !compactActive,
                    visibility: fullOpacity,
                    trackWidth: expanded,
                    inset: 4,
                    optics: !solid,
                    onSelected: widget.onDestinationSelected,
                    foreground: ValueListenableBuilder<int?>(
                      valueListenable: _focusedSlot,
                      builder: (context, slot, _) => Row(
                        children: [
                          for (final destination in MusicDestination.values)
                            Expanded(
                              child: slot == destination.index
                                  ? const _DockFocusRing(
                                      key: ValueKey('dock-keyboard-focus'),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                    fill: lensFill,
                    // All ink is painted above this clean tray.
                    trayBuilder: (context, lift) => KgGlass(
                      key: const ValueKey('dock-tray'),
                      role: KgGlassRole.dock,
                      dockLift: lift,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  face(
                    compactOpacity,
                    compactActive,
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        width: KgNavigation.compactBarWidth,
                        child: IconButton(
                          tooltip: '展开导航',
                          onPressed: widget.onExpand,
                          icon: Icon(
                            MusicDestination.values[selectedIndex].selectedIcon,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Touch is owned by the tray; each slot still has a real keyboard and
/// accessibility activation target, without a competing long-press Tooltip.
class _DockTabControl extends StatelessWidget {
  const _DockTabControl({
    required this.label,
    required this.selected,
    required this.onActivate,
    required this.onHighlight,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onActivate;
  final ValueChanged<bool> onHighlight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    selected: selected,
    onTap: onActivate,
    child: Tooltip(
      message: label,
      excludeFromSemantics: true,
      triggerMode: TooltipTriggerMode.manual,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: onHighlight,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onActivate();
              return null;
            },
          ),
        },
        child: ExcludeSemantics(child: child),
      ),
    ),
  );
}

class _DockFocusRing extends StatelessWidget {
  const _DockFocusRing({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(2),
    child: SizedBox.expand(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              width: 2,
              color: KgColors.of(context).accentHighContrast,
            ),
          ),
        ),
      ),
    ),
  );
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.destination,
    required this.selected,
    required this.color,
  });

  final MusicDestination destination;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(
        selected ? destination.selectedIcon : destination.icon,
        size: 22,
        color: color,
      ),
      const SizedBox(height: 2),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            destination.label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10,
              height: 1.15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ),
    ],
  );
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
      child: Material(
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
    return MergeSemantics(
      key: ValueKey(destination),
      child: Semantics(
        label: destination.label,
        selected: selected,
        button: true,
        child: Ink(
          decoration: ShapeDecoration(
            color: selected ? colors.selected : null,
            shape: selected && contrast
                ? _shape.copyWith(side: BorderSide(color: accent))
                : _shape,
          ),
          child: InkWell(
            customBorder: _shape,
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.focused)) return colors.focus;
              if (states.contains(WidgetState.pressed)) return colors.pressed;
              return null;
            }),
            onTap: onTap,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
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
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: labelColor,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
