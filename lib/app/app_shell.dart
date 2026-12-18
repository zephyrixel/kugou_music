import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  double _travel = 0;
  final _tabLabels = GlobalKey();

  void _goBranch(int index) {
    PlaybackInsets.maybeOf(context)?.onMinimizeNavigation?.call(false);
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
      return Scaffold(
        extendBody: true,
        body: NotificationListener<ScrollNotification>(
          onNotification: _trackContentScroll,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: PlaybackInsets.keyboardVisibleOf(context)
            ? null
            : MusicTabBar(
                labels: _tabLabels,
                selectedIndex: widget.navigationShell.currentIndex,
                density:
                    PlaybackInsets.maybeOf(context)?.navigationDensity ?? 0,
                onExpand: () => PlaybackInsets.maybeOf(
                  context,
                )?.onMinimizeNavigation?.call(false),
                onDestinationSelected: _goBranch,
              ),
      );
    },
  );
}

class MusicTabBar extends StatelessWidget {
  const MusicTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.density = 0,
    this.onExpand,
  });

  final GlobalKey labels;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double density;
  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final accent = MediaQuery.highContrastOf(context)
        ? colors.accentHighContrast
        : colors.accent;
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
            child: Semantics(
              label: destination.label,
              button: true,
              selected: selectedIndex == destination.index,
              onTap: () => onDestinationSelected(destination.index),
              child: Tooltip(
                message: destination.label,
                excludeFromSemantics: true,
                child: InkWell(
                  excludeFromSemantics: true,
                  customBorder: const StadiumBorder(),
                  overlayColor: WidgetStatePropertyAll(colors.pressed),
                  onTap: () => onDestinationSelected(destination.index),
                  child: ExcludeSemantics(
                    child: label(destination, colors.textPrimary),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        KgNavigation.dockInset,
        0,
        KgNavigation.dockInset,
        KgNavigation.bottomGap,
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: KgNavigation.bottomGap),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final expanded = constraints.maxWidth;
            final width =
                expanded + (KgNavigation.compactBarWidth - expanded) * density;
            final compactOpacity = const Interval(
              0.32,
              0.84,
            ).transform(density);
            final fullOpacity =
                1 - const Interval(0.18, 0.66).transform(density);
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
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: SizedBox(
                width: width,
                height: KgNavigation.contentHeightOf(context) + 8,
                child: KgLiquidSelection(
                  selectedIndex: selectedIndex,
                  opticalSource: labels,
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
                  optics:
                      !MediaQuery.highContrastOf(context) &&
                      !KgGlassSettings.solidOf(context),
                  onSelected: onDestinationSelected,
                  fill: colors.selected,
                  // Only the lens deforms. The tray's label coordinates
                  // must stay aligned with its clipped and sampled copies.
                  child: KgGlass(
                    role: KgGlassRole.dock,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        face(
                          fullOpacity,
                          !compactActive,
                          OverflowBox(
                            alignment: Alignment.centerLeft,
                            minWidth: expanded,
                            maxWidth: expanded,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: RepaintBoundary(
                                key: labels,
                                child: FocusTraversalGroup(child: content),
                              ),
                            ),
                          ),
                        ),
                        face(
                          compactOpacity,
                          compactActive,
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: KgNavigation.compactBarWidth,
                              child: IconButton(
                                tooltip: '展开导航',
                                onPressed: onExpand,
                                icon: Icon(
                                  MusicDestination
                                      .values[selectedIndex]
                                      .selectedIcon,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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
            NavigationRail(
              scrollable: true,
              minWidth: KgNavigation.railWidthOf(context),
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              labelType: NavigationRailLabelType.all,
              backgroundColor: colors.surface,
              groupAlignment: -0.8,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 18),
                child: Icon(
                  Icons.graphic_eq_rounded,
                  color: colors.accent,
                  size: 28,
                ),
              ),
              destinations: [
                for (final destination in MusicDestination.values)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: colors.divider),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
