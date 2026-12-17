import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_liquid_motion.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/features/player/mini_player.dart';

/// Lives on the root shell route, outside its nested content navigator. This
/// keeps one player alive across details and puts its Hero on the same navigator
/// as the full-screen player. Root modal routes naturally cover both.
class PlaybackShell extends ConsumerStatefulWidget {
  const PlaybackShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<PlaybackShell> createState() => _PlaybackShellState();
}

class _PlaybackShellState extends ConsumerState<PlaybackShell>
    with SingleTickerProviderStateMixin {
  final _playerKey = GlobalKey();
  late final _navigationDensity = AnimationController.unbounded(vsync: this);
  bool _minimizingNavigation = false;

  void _setMinimized(bool minimize) {
    if (_minimizingNavigation == minimize) return;
    setState(() => _minimizingNavigation = minimize);
    final target = minimize ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _navigationDensity.value = target;
    } else {
      _navigationDensity.animateWith(
        kgLiquidSpring(
          _navigationDensity.value,
          target,
          _navigationDensity.velocity.clamp(-7, 7),
        ),
      );
    }
  }

  @override
  void dispose() {
    _navigationDensity.dispose();
    super.dispose();
  }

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
      final height = _playerKey.currentContext?.size?.height;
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
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= KgBreakpoints.navigationRail;
        final railWidth = wide && _hasNavigation
            ? KgNavigation.railWidthOf(context) + 1
            : 0.0;
        final navigationHeight = !wide && _hasNavigation
            ? KgNavigation.barHeightOf(context)
            : 0.0;
        final safeArea = MediaQuery.viewPaddingOf(context);
        return StreamBuilder<MediaItem?>(
          stream: handler.mediaItem,
          initialData: handler.mediaItem.value,
          builder: (context, snapshot) {
            final visible = snapshot.data != null && !keyboard;
            // Keep feedback above the nested navigation bar even before a song
            // is selected. Zero width reserves geometry without intercepting
            // touches or exposing an empty player to accessibility services.
            final navigationSpace = !keyboard && navigationHeight > 0
                ? SizedBox(width: 0, height: navigationHeight)
                : null;
            if (visible) _measurePlayer();
            final canMinimize = visible && navigationHeight > 0;
            return AnimatedBuilder(
              animation: _navigationDensity,
              builder: (context, _) {
                final density = canMinimize
                    ? _navigationDensity.value.clamp(0.0, 1.0)
                    : 0.0;
                final leading = (KgNavigation.compactBarWidth + 12) * density;
                final frameInset = wide ? 16.0 : KgNavigation.dockInset;
                final playerLift = navigationHeight > 0
                    ? navigationHeight +
                          KgNavigation.barToPlayerGap -
                          KgNavigation.bottomGap
                    : 0.0;
                return PlaybackInsets(
                  bottom: visible ? (_playerHeight + 12) * (1 - density) : 0,
                  keyboardVisible: keyboard,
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
                      railWidth + leading,
                    ),
                    floatingActionButton: !visible
                        ? navigationSpace
                        : Padding(
                            padding: EdgeInsets.only(
                              bottom: playerLift * (1 - density),
                            ),
                            child: SizedBox(
                              width: math.min(
                                760,
                                math.max(
                                  0,
                                  constraints.maxWidth -
                                      safeArea.horizontal -
                                      railWidth -
                                      leading -
                                      2 * frameInset,
                                ),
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
                                      child: MiniPlayer(
                                        key: _playerKey,
                                        density: density,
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
  const _PlayerLocation(this.railWidth);

  final double railWidth;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
    geometry.minViewPadding.left +
        railWidth +
        (geometry.scaffoldSize.width -
                geometry.minViewPadding.horizontal -
                railWidth -
                geometry.floatingActionButtonSize.width) /
            2,
    geometry.scaffoldSize.height -
        geometry.minViewPadding.bottom -
        geometry.floatingActionButtonSize.height -
        12,
  );
}
