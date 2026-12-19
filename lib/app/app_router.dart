import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/models/playlist.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/animated_branch_container.dart';
import 'package:kgmusic/app/app_shell.dart';
import 'package:kgmusic/app/playback_shell.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/app/navigation_focus_policy.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/features/account/account_screen.dart';
import 'package:kgmusic/features/auth/auth_controller.dart';
import 'package:kgmusic/features/auth/auth_route_policy.dart';
import 'package:kgmusic/features/auth/launch_placeholder.dart';
import 'package:kgmusic/features/auth/login_screen.dart';
import 'package:kgmusic/features/home/home_screen.dart';
import 'package:kgmusic/features/home/discover_screen.dart';
import 'package:kgmusic/features/library/library_collection_screen.dart';
import 'package:kgmusic/features/library/library_screen.dart';
import 'package:kgmusic/features/downloads/downloads_screen.dart';
import 'package:kgmusic/features/logging/log_settings_screen.dart';
import 'package:kgmusic/features/player/player_screen.dart';
import 'package:kgmusic/features/player/player_status_bar.dart';
import 'package:kgmusic/features/playlists/playlist_detail_screen.dart';
import 'package:kgmusic/features/search/search_screen.dart';
import 'package:kgmusic/features/settings/settings_screen.dart';

GoRouter createAppRouter(AuthController auth) =>
    _router(auth, PlayerDockAnchor());

GoRouter _router(AuthController auth, PlayerDockAnchor dock) => GoRouter(
  refreshListenable: auth,
  redirect: (context, state) => authRedirect(
    status: auth.status,
    authenticated: auth.authenticated,
    location: state.matchedLocation,
  ),
  observers: [KeyboardDismissNavigatorObserver()],
  routes: [
    GoRoute(
      path: '/launch',
      pageBuilder: (context, state) => NoTransitionPage<void>(
        key: state.pageKey,
        child: const LaunchPlaceholder(),
      ),
    ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => _contentPage(
        context: context,
        state: state,
        child: const LoginScreen(),
        brief: true,
      ),
    ),
    ShellRoute(
      observers: [KeyboardDismissNavigatorObserver()],
      builder: (context, state, child) => PlaybackShell(
        location: state.uri.path,
        dockAnchor: dock,
        child: child,
      ),
      routes: [
        StatefulShellRoute(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell: navigationShell),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              AnimatedBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          branches: [
            for (final destination in MusicDestination.values)
              StatefulShellBranch(
                observers: [KeyboardDismissNavigatorObserver()],
                routes: [
                  switch (destination) {
                    MusicDestination.home => GoRoute(
                      path: destination.path,
                      builder: (_, _) => const HomeScreen(),
                    ),
                    MusicDestination.discover => GoRoute(
                      path: destination.path,
                      builder: (_, _) => const DiscoverScreen(),
                    ),
                    MusicDestination.radio => GoRoute(
                      path: destination.path,
                      builder: (_, _) => const RadioScreen(),
                    ),
                    MusicDestination.search => GoRoute(
                      path: destination.path,
                      builder: (_, _) => const SearchScreen(),
                    ),
                    MusicDestination.library => GoRoute(
                      path: destination.path,
                      builder: (_, _) => const LibraryScreen(),
                      routes: [
                        GoRoute(
                          path: 'playlists',
                          pageBuilder: (context, state) => _contentPage(
                            context: context,
                            state: state,
                            child: const LibraryScreen(playlistsOnly: true),
                          ),
                        ),
                        GoRoute(
                          path: 'favorites',
                          pageBuilder: (context, state) => _contentPage(
                            context: context,
                            state: state,
                            child: const LibraryCollectionScreen(
                              kind: LibraryCollectionKind.favorites,
                            ),
                          ),
                        ),
                        GoRoute(
                          path: 'downloads',
                          pageBuilder: (context, state) => _contentPage(
                            context: context,
                            state: state,
                            child: DownloadsScreen(
                              showQueue:
                                  state.uri.queryParameters['tab'] == 'queue',
                            ),
                          ),
                        ),
                        GoRoute(
                          path: 'history',
                          pageBuilder: (context, state) => _contentPage(
                            context: context,
                            state: state,
                            child: const LibraryCollectionScreen(
                              kind: LibraryCollectionKind.history,
                            ),
                          ),
                        ),
                      ],
                    ),
                  },
                ],
              ),
          ],
        ),
        GoRoute(
          path: '/account',
          pageBuilder: (context, state) => _contentPage(
            context: context,
            state: state,
            child: const AccountScreen(),
          ),
        ),
        GoRoute(
          path: '/account/settings',
          pageBuilder: (context, state) => _contentPage(
            context: context,
            state: state,
            child: const SettingsScreen(),
          ),
        ),
        GoRoute(
          path: '/account/logs',
          pageBuilder: (context, state) => _contentPage(
            context: context,
            state: state,
            child: const LogSettingsScreen(),
          ),
        ),
        GoRoute(
          path: '/playlist',
          pageBuilder: (context, state) => _contentPage(
            context: context,
            state: state,
            child: PlaylistDetailScreen(
              source: PlaylistTarget.parse(state.extra),
            ),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/player',
      pageBuilder: (context, state) => PlayerTransitionPage<void>(
        key: state.pageKey,
        reduceMotion: MediaQuery.disableAnimationsOf(context),
        dockFrame: state.extra,
        dockAnchor: dock,
        child: const PlayerStatusBar(child: PlayerScreen()),
      ),
    ),
  ],
);

Page<void> _contentPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
  bool brief = false,
}) {
  final platform = Theme.of(context).platform;
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  if (!brief &&
      (platform == TargetPlatform.android || platform == TargetPlatform.iOS)) {
    return _GlassContentPage(
      key: state.pageKey,
      reduceMotion: reduceMotion,
      child: child,
    );
  }

  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: KgMotion.resolve(
      context,
      brief ? KgMotion.fast : KgMotion.pageEnter,
    ),
    reverseTransitionDuration: KgMotion.resolve(
      context,
      brief ? KgMotion.fast : KgMotion.pageExit,
    ),
    child: child,
    transitionsBuilder: (context, animation, _, child) {
      final page = _contentSurface(context, child);
      if (MediaQuery.disableAnimationsOf(context)) return page;
      final progress = animation.drive(CurveTween(curve: KgMotion.standard));
      return ClipRect(
        child: AnimatedBuilder(
          animation: progress,
          child: page,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, (brief ? 12.0 : 24.0) * (1 - progress.value)),
            child: child,
          ),
        ),
      );
    },
  );
}

// Adapt the library's route to GoRouter's Page, not to a second Navigator.
// GoRouter retains the same route keys, auth redirects and per-tab history.
class _GlassContentPage extends Page<void> {
  const _GlassContentPage({
    required super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _GlassContentRoute(this);
}

class _GlassContentRoute extends glass.GlassPageRoute<void> {
  _GlassContentRoute(_GlassContentPage page)
    : super(
        builder: (_) => page.child,
        settings: page,
        allowSnapshotting: false,
      );

  _GlassContentPage get _page => settings as _GlassContentPage;

  // Navigator can update a Page without recreating its Route.
  @override
  Widget buildContent(BuildContext context) =>
      _contentSurface(context, _page.child);

  @override
  Duration get transitionDuration =>
      _page.reduceMotion ? Duration.zero : super.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _page.reduceMotion ? Duration.zero : super.reverseTransitionDuration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

// A detail's transparent scroll view must never paint its text over old rows.
Widget _contentSurface(BuildContext context, Widget child) => ColoredBox(
  key: const ValueKey('content-route-surface'),
  color: Theme.of(context).scaffoldBackgroundColor,
  child: child,
);
