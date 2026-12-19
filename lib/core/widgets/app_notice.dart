import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// At most one transient notice per shell. A new error immediately replaces a
/// success; successes never evict an error. No visual backlog may follow the
/// user to an unrelated screen.
final _activeNotices = Expando<_Notice>('app notice');

class _Notice {
  _Notice(
    this.message,
    this.isError, {
    required this.routeScoped,
    this.identity,
    this.onRetry,
    this.topOffset = 12,
  });
  final String message;
  final bool isError;
  bool routeScoped;
  final Object? identity;
  final VoidCallback? onRetry;
  final double topOffset;
  late final OverlayEntry entry;

  void dismiss() {
    entry.remove();
    entry.dispose();
  }
}

void showAppError(BuildContext context, String message) =>
    _showFromRoute(context, message, isError: true);

void showAppMessage(BuildContext context, String message) =>
    _showFromRoute(context, message, isError: false);

void showAppNoticeWithMessenger(
  GlobalKey<ScaffoldMessengerState> messengerKey,
  String message, {
  required OverlayState? overlay,
  bool isError = true,
  Object? identity,
  VoidCallback? onRetry,
  double topOffset = 12,
}) {
  final messenger = messengerKey.currentState;
  final context = messengerKey.currentContext;
  if (messenger == null || context == null || overlay == null) return;
  _showNotice(
    context,
    overlay,
    messenger,
    message,
    isError: isError,
    routeScoped: false,
    identity: identity,
    onRetry: onRetry,
    topOffset: topOffset,
  );
}

void clearAppNotice(ScaffoldMessengerState messenger, {Object? identity}) {
  final notice = _activeNotices[messenger];
  if (notice == null ||
      (identity != null && !identical(notice.identity, identity))) {
    return;
  }
  _activeNotices[messenger] = null;
  notice.dismiss();
}

/// Route notifications can occur while Navigator is building. Only dismiss
/// the notice that belonged to the departing route, not one the new route
/// may already have presented by the time the next frame is painted.
void expireAppNoticeBeforeNextFrame(ScaffoldMessengerState messenger) {
  final notice = _activeNotices[messenger];
  if (notice == null || !notice.routeScoped) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (messenger.mounted &&
        notice.routeScoped &&
        identical(_activeNotices[messenger], notice)) {
      clearAppNotice(messenger);
    }
  });
}

void _showFromRoute(
  BuildContext context,
  String message, {
  required bool isError,
}) {
  if (!context.mounted ||
      !TickerMode.valuesOf(context).enabled ||
      ModalRoute.isCurrentOf(context) == false) {
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (messenger == null || overlay == null) return;
  _showNotice(
    context,
    overlay,
    messenger,
    message,
    isError: isError,
    routeScoped: true,
  );
}

void _showNotice(
  BuildContext context,
  OverlayState overlay,
  ScaffoldMessengerState messenger,
  String message, {
  required bool isError,
  required bool routeScoped,
  Object? identity,
  VoidCallback? onRetry,
  double topOffset = 12,
}) {
  final previous = _activeNotices[messenger];
  if (previous != null) {
    if (previous.isError && !isError) return;
    if (previous.message == message &&
        previous.isError == isError &&
        identical(previous.identity, identity)) {
      // A matching system error still outlives its originating screen.
      // Keep the existing visual item and its original dismissal timer.
      if (!routeScoped) previous.routeScoped = false;
      return;
    }
  }
  clearAppNotice(messenger);
  final notice = _Notice(
    message,
    isError,
    routeScoped: routeScoped,
    identity: identity,
    onRetry: onRetry,
    topOffset: topOffset,
  );
  final themes = routeScoped
      ? InheritedTheme.capture(from: context, to: overlay.context)
      : null;

  void dismiss() {
    if (identical(_activeNotices[messenger], notice)) clearAppNotice(messenger);
  }

  notice.entry = OverlayEntry(
    builder: (context) {
      final child = _NoticeTimer(
        onTimeout: dismiss,
        child: _noticeContent(context, notice, dismiss),
      );
      return themes?.wrap(child) ?? child;
    },
  );
  _activeNotices[messenger] = notice;
  overlay.insert(notice.entry);
}

Widget _noticeContent(
  BuildContext context,
  _Notice notice,
  VoidCallback dismiss,
) => PositionedDirectional(
  start: 16,
  end: 16,
  top: MediaQuery.paddingOf(context).top + notice.topOffset,
  child: Align(
    alignment: Alignment.topCenter,
    child: glass.GlassToast(
      message: notice.message,
      position: glass.GlassToastPosition.top,
      type: notice.isError
          ? glass.GlassToastType.error
          : glass.GlassToastType.neutral,
      icon: Icon(
        notice.isError
            ? CupertinoIcons.exclamationmark_circle
            : CupertinoIcons.checkmark_circle,
      ),
      action: notice.isError
          ? glass.GlassToastAction(
              label: notice.onRetry != null
                  ? '重试'
                  : MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () {
                dismiss();
                notice.onRetry?.call();
              },
            )
          : null,
      dismissible: false,
    ),
  ),
);

/// Own the timeout in the overlay subtree so disposal also stops the timer
/// when the whole app disappears before the toast expires.
class _NoticeTimer extends StatefulWidget {
  const _NoticeTimer({required this.onTimeout, required this.child});

  final VoidCallback onTimeout;
  final Widget child;

  @override
  State<_NoticeTimer> createState() => _NoticeTimerState();
}

class _NoticeTimerState extends State<_NoticeTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), widget.onTimeout);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
