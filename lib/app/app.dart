import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/app_router.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/app/notification_navigation_controller.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/app_notice.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_scroll_behavior.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/features/player/player_issue_notice.dart';

class KgMusicApp extends ConsumerStatefulWidget {
  const KgMusicApp({super.key});

  @override
  ConsumerState<KgMusicApp> createState() => _KgMusicAppState();
}

class _KgMusicAppState extends ConsumerState<KgMusicApp> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router;
  ({ValueKey<String>? key, Uri uri})? _noticePage;
  StreamSubscription<bool>? _notificationClickSubscription;
  StreamSubscription<PlaybackIssue?>? _playbackIssueSubscription;
  StreamSubscription<String?>? _playbackMessageSubscription;
  PlaybackIssue? _announcedIssue;
  late final NotificationNavigationController _notificationNavigationController;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    _router = createAppRouter(auth);
    _router.routerDelegate.addListener(_clearNoticeOnNavigation);
    _notificationNavigationController = NotificationNavigationController(
      router: _router,
      hasMediaItem: () =>
          ref.read(audioHandlerProvider).mediaItem.value != null,
      isMounted: () => mounted,
    );
    _notificationClickSubscription = AudioService.notificationClicked
        .where((clicked) => clicked)
        .listen((_) {
          _notificationNavigationController.openNotificationTarget();
        });
    final handler = ref.read(audioHandlerProvider);
    _playbackIssueSubscription = handler.playbackIssueStream.listen((issue) {
      if (!mounted || !identical(handler.playbackIssue, issue)) return;
      _presentPlaybackIssue(handler, issue);
    });
    _playbackMessageSubscription = handler.messages.listen((message) {
      if (!mounted || message == null || !_playerIsOpen) return;
      if (ref.read(authControllerProvider).authenticated) {
        showAppNoticeWithMessenger(
          _scaffoldMessengerKey,
          message,
          overlay: _router.routerDelegate.navigatorKey.currentState?.overlay,
          isError: false,
          topOffset: 56,
        );
      }
    });
  }

  @override
  void dispose() {
    unawaited(_notificationClickSubscription?.cancel());
    unawaited(_playbackIssueSubscription?.cancel());
    unawaited(_playbackMessageSubscription?.cancel());
    _notificationNavigationController.dispose();
    _router.routerDelegate.removeListener(_clearNoticeOnNavigation);
    _router.dispose();
    super.dispose();
  }

  bool get _playerIsOpen =>
      _router.routerDelegate.currentConfiguration.isNotEmpty &&
      _router.routerDelegate.state.matchedLocation == '/player';

  void _presentPlaybackIssue(MusicAudioHandler handler, PlaybackIssue? issue) {
    final previous = _announcedIssue;
    if (identical(previous, issue)) return;
    _announcedIssue = null;
    final messenger = _scaffoldMessengerKey.currentState;
    if (previous != null && messenger != null) {
      clearAppNotice(messenger, identity: previous);
    }
    // First-source failures use an empty-state recovery action, not a second
    // announcement. When a song exists, the toast doesn't take its place.
    if (issue == null ||
        handler.mediaItem.value == null ||
        !ref.read(authControllerProvider).authenticated) {
      return;
    }
    _announcedIssue = issue;
    showAppNoticeWithMessenger(
      _scaffoldMessengerKey,
      '${issue.song.title}：${playbackIssueExplanation(issue.kind)}',
      overlay: _router.routerDelegate.navigatorKey.currentState?.overlay,
      identity: issue,
      topOffset: 56,
      onRetry: issue.canRetry
          ? () => unawaited(handler.retryPlaybackIssue(issue))
          : null,
    );
  }

  void _clearNoticeOnNavigation() {
    final delegate = _router.routerDelegate;
    final configuration = delegate.currentConfiguration;
    // A pushed page has its own key even when the URL under it never
    // changes. The top URI additionally distinguishes parameter changes.
    final current = configuration.isNotEmpty ? delegate.state : null;
    final page = (
      key: current?.pageKey,
      uri: current?.uri ?? configuration.uri,
    );
    if (_noticePage == page) return;
    _noticePage = page;
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    expireAppNoticeBeforeNextFrame(messenger);
    if (page.uri.path == '/login' || page.uri.path == '/launch') {
      final issue = _announcedIssue;
      _announcedIssue = null;
      if (issue != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (messenger.mounted) clearAppNotice(messenger, identity: issue);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'KGMusic',
    scrollBehavior: const KgScrollBehavior(),
    debugShowCheckedModeBanner: false,
    theme: buildKgTheme(),
    darkTheme: buildKgTheme(brightness: Brightness.dark),
    scaffoldMessengerKey: _scaffoldMessengerKey,
    routerConfig: _router,
    builder: (context, child) {
      final appearance = ref.watch(
        appSettingsControllerProvider.select(
          (controller) => (
            solid: controller.settings.reduceTransparency,
            rendering: controller.settings.glassRendering,
          ),
        ),
      );
      final content = AnnotatedRegion<SystemUiOverlayStyle>(
        value: kgSystemUiOverlayFor(Theme.of(context).brightness),
        child: KgGlassSettings(
          solid: appearance.solid,
          rendering: appearance.rendering,
          child: AppErrorListener(
            bus: ref.watch(appErrorBusProvider),
            messengerKey: _scaffoldMessengerKey,
            navigatorKey: _router.routerDelegate.navigatorKey,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );
      if (!_supportsDesktopShortcuts) return content;
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.space): _togglePlayback,
          const SingleActivator(LogicalKeyboardKey.arrowLeft, control: true):
              _previous,
          const SingleActivator(LogicalKeyboardKey.arrowRight, control: true):
              _next,
          for (final (index, key) in [
            LogicalKeyboardKey.digit1,
            LogicalKeyboardKey.digit2,
            LogicalKeyboardKey.digit3,
            LogicalKeyboardKey.digit4,
            LogicalKeyboardKey.digit5,
          ].indexed)
            SingleActivator(key, control: true): () =>
                _navigate(MusicDestination.values[index].path),
        },
        child: content,
      );
    },
  );

  bool get _supportsDesktopShortcuts =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows);

  bool get _editingText {
    final context = FocusManager.instance.primaryFocus?.context;
    return context != null &&
        context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _togglePlayback() {
    if (_editingText) return;
    final handler = ref.read(audioHandlerProvider);
    final playing = handler.playbackState.value.playing;
    unawaited(playerCommand(handler, playing ? handler.pause : handler.play)());
  }

  void _previous() {
    if (_editingText) return;
    final handler = ref.read(audioHandlerProvider);
    unawaited(playerCommand(handler, handler.skipToPrevious)());
  }

  void _next() {
    if (_editingText) return;
    final handler = ref.read(audioHandlerProvider);
    unawaited(playerCommand(handler, handler.skipToNext)());
  }

  void _navigate(String location) {
    if (!_editingText) _router.go(location);
  }
}
