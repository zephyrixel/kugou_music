import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/player_navigation.dart';

/// Turns notification clicks into an idempotent navigation action.
///
/// Notification click events can arrive more than once while Android resumes
/// the activity. Wait until the frame can safely submit a route. After that
/// the router owns deduplication until the request commits or is redirected.
class NotificationNavigationController {
  NotificationNavigationController({
    required this.router,
    required this.hasMediaItem,
    required this.isMounted,
  });

  static const playerPath = '/player';
  static const homePath = '/';

  final GoRouter router;
  final bool Function() hasMediaItem;
  final bool Function() isMounted;

  bool _dispatchQueued = false;
  bool _disposed = false;

  void openNotificationTarget() {
    if (_disposed || _dispatchQueued) return;
    _dispatchQueued = true;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      _dispatchQueued = false;
      if (_disposed || !isMounted()) return;

      if (hasMediaItem()) {
        // Also used by the dock; checks the pending request and committed top.
        openPlayer(router);
      } else if (!_isAtOrGoingHome()) {
        router.go(homePath);
      }
    });
    // Post-frame callbacks alone do not start an idle frame.
    binding.ensureVisualUpdate();
  }

  bool _isAtOrGoingHome() {
    final delegate = router.routerDelegate;
    final request = router.routeInformationProvider.value;
    return (delegate.currentConfiguration.isNotEmpty &&
            delegate.state.matchedLocation == homePath) ||
        (request.state is RouteInformationState &&
            request.uri.path == homePath);
  }

  void dispose() {
    _disposed = true;
  }
}
