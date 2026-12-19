import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/app_router.dart';
import 'package:kgmusic/app/music_destination.dart';
import 'package:kgmusic/app/notification_navigation_controller.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/widgets/app_notice.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_scroll_behavior.dart';
import 'package:kgmusic/core/widgets/app_error_bus.dart';
import 'package:kgmusic/features/player/player_command.dart';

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
  }

  @override
  void dispose() {
    unawaited(_notificationClickSubscription?.cancel());
    _notificationNavigationController.dispose();
    _router.routerDelegate.removeListener(_clearNoticeOnNavigation);
    _router.dispose();
    super.dispose();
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
    if (messenger != null) expireAppNoticeBeforeNextFrame(messenger);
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
      final content = glass.LiquidGlassWidgets.wrap(
        brightnessResolver: Theme.maybeBrightnessOf,
        theme: const glass.GlassThemeData.ios27(),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: kgSystemUiOverlayFor(Theme.of(context).brightness),
          child: KgGlassSettings(
            solid: ref.watch(
              appSettingsControllerProvider.select(
                (controller) => controller.settings.reduceTransparency,
              ),
            ),
            child: AppErrorListener(
              bus: ref.watch(appErrorBusProvider),
              messengerKey: _scaffoldMessengerKey,
              navigatorKey: _router.routerDelegate.navigatorKey,
              child: child ?? const SizedBox.shrink(),
            ),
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
