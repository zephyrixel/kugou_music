import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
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
  bool _compressed = false;
  double _travel = 0;

  void _goBranch(int index) {
    if (_compressed) setState(() => _compressed = false);
    _travel = 0;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  bool _trackContentScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    final delta = notification.scrollDelta;
    if (notification.depth != 0 ||
        notification.dragDetails == null ||
        metrics.axis != Axis.vertical ||
        metrics.outOfRange ||
        delta == null) {
      return false;
    }
    if ((_travel < 0) != (delta < 0)) _travel = 0;
    _travel += delta;
    final compress = metrics.extentBefore > 36 && _travel > 36;
    final expand = metrics.extentBefore <= 8 || _travel < -24;
    if ((compress && !_compressed) || (expand && _compressed)) {
      setState(() => _compressed = compress);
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
        body: NotificationListener<ScrollUpdateNotification>(
          onNotification: _trackContentScroll,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: PlaybackInsets.keyboardVisibleOf(context)
            ? null
            : MusicTabBar(
                selectedIndex: widget.navigationShell.currentIndex,
                compressed: _compressed,
                onDestinationSelected: _goBranch,
              ),
      );
    },
  );
}

class MusicTabBar extends StatelessWidget {
  const MusicTabBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.compressed = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool compressed;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    final foreground = colors.textPrimary;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth / MusicDestination.values.length;
        return Stack(
          fit: StackFit.expand,
          children: [
            AnimatedPositionedDirectional(
              duration: KgMotion.resolve(context, KgMotion.selection),
              curve: Curves.easeOutCubic,
              start: selectedIndex * slot,
              width: slot,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colors.selected,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ),
            Row(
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
                            child: _TabLabel(
                              destination: destination,
                              selected: selectedIndex == destination.index,
                              color: selectedIndex == destination.index
                                  ? colors.accent
                                  : foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, KgNavigation.bottomGap),
      child: Padding(
        padding: const EdgeInsets.only(bottom: KgNavigation.bottomGap),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final extra = compressed
                ? ((constraints.maxWidth - 248) / 2).clamp(0.0, 12.0)
                : 0.0;
            return AnimatedPadding(
              duration: KgMotion.resolve(context, KgMotion.navigation),
              curve: KgMotion.standard,
              padding: EdgeInsets.symmetric(horizontal: extra),
              child: KgGlass(
                clear: true,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: SizedBox(
                    height: KgNavigation.contentHeightOf(context),
                    child: FocusTraversalGroup(child: content),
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
        size: 23,
        color: color,
      ),
      const SizedBox(height: 2),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          destination.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            height: 1.15,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: color,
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
