import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/dock_layout.dart';
import 'package:kgmusic/app/dock_keyboard_transition.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:flutter/physics.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/player/mini_player.dart';
import 'package:kgmusic/features/player/player_issue_notice.dart';
import 'package:kgmusic/features/player/player_media_builder.dart';

/// Lives on the root shell route, outside its nested content navigator. This
/// keeps one player alive across details and puts its Hero on the same navigator
/// as the full-screen player. Root modal routes naturally cover both.
class PlaybackShell extends ConsumerStatefulWidget {
  const PlaybackShell({
    super.key,
    required this.location,
    required this.child,
    this.dockAnchor,
  });

  final String location;
  final Widget child;
  final PlayerDockAnchor? dockAnchor;

  @override
  ConsumerState<PlaybackShell> createState() => _PlaybackShellState();
}

class _PlaybackShellState extends ConsumerState<PlaybackShell>
    with SingleTickerProviderStateMixin {
  late final _playerKey = widget.dockAnchor?.key ?? GlobalKey();
  late final _navigationDensity = AnimationController.unbounded(vsync: this);
  bool _minimizingNavigation = false;

  void _setMinimized(bool minimize) {
    if (_minimizingNavigation == minimize) return;
    setState(() => _minimizingNavigation = minimize);
    _animateDensity(minimize);
  }

  void _animateDensity(bool minimize) {
    final target = minimize ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _navigationDensity.value = target;
    } else {
      _navigationDensity.animateWith(
        SpringSimulation(
          // Match GlassTabBar.minimizable's default collapse spring. This
          // drives adjacent layout only; the package owns the dock motion.
          const SpringDescription(mass: 1, stiffness: 350, damping: 30),
          _navigationDensity.value,
          target,
          _navigationDensity.velocity.clamp(-7, 7),
          tolerance: const Tolerance(distance: 0.001, velocity: 0.012),
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void didUpdateWidget(covariant PlaybackShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_minimizingNavigation && !_sameDestination(oldWidget.location)) {
      _minimizingNavigation = false;
      _animateDensity(false);
    }
  }

  bool _sameDestination(String previous) => MusicDestination.values.any(
    (destination) =>
        destination.matches(previous) && destination.matches(widget.location),
  );

  @override
  void dispose() {
    widget.dockAnchor?.clear();
    _navigationDensity.dispose();
    super.dispose();
  }

  final _playerFootprintKey = GlobalKey();
  double _playerHeight = KgNavigation.miniPlayerHeight;
  bool _measurementPending = false;

  bool get _hasNavigation => MusicDestination.values.any(
    (destination) => destination.matches(widget.location),
  );

  void _measurePlayer() {
    if (_measurementPending) return;
    _measurementPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementPending = false;
      if (!mounted) return;
      widget.dockAnchor?.measure();
      final height = _playerFootprintKey.currentContext?.size?.height;
      if (height != null &&
          height > 0 &&
          (height - _playerHeight).abs() > 0.5) {
        setState(() => _playerHeight = height);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboard = keyboardInset > 0;
    final searchHandoff =
        MusicDestination.search.matches(widget.location) &&
        PlaybackInsets.mobileSearchHandoffOf(context);
    final chromeVisibility = searchHandoff
        ? 1 - PlaybackInsets.searchKeyboardProgress(context, keyboardInset)
        : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= KgBreakpoints.navigationRail;
        final railWidth = wide && _hasNavigation
            ? KgNavigation.railWidthOf(context) + 1
            : 0.0;
        final hasTabs = !wide && _hasNavigation;
        final layout = DockLayout(context, wide: wide, hasTabs: hasTabs);
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return PlayerMediaBuilder(
          handler: handler,
          builder: (context, item, preparing, issue) {
            final hasPlayer = item != null || preparing || issue != null;
            final visible = hasPlayer && (!keyboard || searchHandoff);
            // Keep feedback above the nested navigation bar even before a song
            // is selected. Zero width reserves geometry without intercepting
            // touches or exposing an empty player to accessibility services.
            final navigationSpace = !keyboard && hasTabs
                ? SizedBox(width: 0, height: layout.height)
                : null;
            final canMinimize =
                visible && hasTabs && !keyboard && issue == null;
            return AnimatedBuilder(
              animation: _navigationDensity,
              builder: (context, _) {
                if (!keyboard) _measurePlayer();
                final density = visible && hasTabs && issue == null
                    ? _navigationDensity.value.clamp(0.0, 1.0)
                    : 0.0;
                final reserved =
                    railWidth + (KgNavigation.compactBarWidth + 12) * density;
                final margins = layout.margins;
                final left = margins.left + (rtl ? 0.0 : reserved);
                final right = margins.right + (rtl ? reserved : 0.0);
                final restingBottom =
                    margins.bottom + (visible ? layout.playerLift(density) : 0);
                return PlaybackInsets(
                  bottom: visible
                      ? (_playerHeight + 12) *
                            (1 - density) *
                            (chromeVisibility ?? 1)
                      : 0,
                  keyboardVisible: keyboard,
                  keyboardInset: keyboardInset,
                  keyboardChromeVisibility: chromeVisibility,
                  navigationDensity: density,
                  minimizingNavigation: canMinimize && _minimizingNavigation,
                  onMinimizeNavigation: canMinimize ? _setMinimized : null,
                  child: Scaffold(
                    // Resize here once. PlaybackInsets transports keyboard
                    // visibility to nested pages after Scaffold consumes it.
                    body: widget.child,
                    floatingActionButtonAnimator:
                        FloatingActionButtonAnimator.noAnimation,
                    floatingActionButtonLocation: _PlayerLocation(
                      left: left,
                      right: right,
                      // Scaffold positions feedback relative to this FAB even
                      // while its visible content is offstage.
                      bottom: visible && keyboard
                          ? math.max(restingBottom, keyboardInset)
                          : restingBottom,
                    ),
                    floatingActionButton: !visible
                        ? navigationSpace
                        : SizedBox(
                            width: math.min(
                              760,
                              math.max(0, constraints.maxWidth - left - right),
                            ),
                            child:
                                NotificationListener<
                                  SizeChangedLayoutNotification
                                >(
                                  onNotification: (_) {
                                    _measurePlayer();
                                    return false;
                                  },
                                  child: SizeChangedLayoutNotifier(
                                    child: DockKeyboardTransition(
                                      visibility: chromeVisibility ?? 1,
                                      blocksInput: keyboard,
                                      child: Column(
                                        key: _playerFootprintKey,
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (issue != null)
                                            PlayerIssueNotice(
                                              handler: handler,
                                              issue: issue,
                                            ),
                                          if (issue != null &&
                                              (item != null || preparing))
                                            const SizedBox(height: 6),
                                          MiniPlayer(
                                            key: _playerKey,
                                            density: density,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                          ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _PlayerLocation extends FloatingActionButtonLocation {
  const _PlayerLocation({
    required this.left,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double right;
  final double bottom;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
    left +
        (geometry.scaffoldSize.width -
                left -
                right -
                geometry.floatingActionButtonSize.width) /
            2,
    geometry.scaffoldSize.height -
        bottom -
        geometry.floatingActionButtonSize.height,
  );
}
