import 'package:flutter/material.dart';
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
        child: const PlayerScreen(),
      ),
    ),
  ],
);

CustomTransitionPage<void> _contentPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
  bool brief = false,
}) => CustomTransitionPage<void>(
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
  transitionsBuilder: (context, animation, secondary, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final progress = animation.drive(CurveTween(curve: KgMotion.standard));
    final distance = brief ? 12.0 : 24.0;
    // Translate the route without attenuating its live glass backdrop.
    return ClipRect(
      child: AnimatedBuilder(
        animation: progress,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, distance * (1 - progress.value)),
          child: child,
        ),
      ),
    );
  },
);
