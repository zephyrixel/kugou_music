import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// At most one transient notice per shell. A new error immediately replaces a
/// success; successes never evict an error. No visual backlog may follow the
/// user to an unrelated screen.
final _activeNotices = Expando<_Notice>('app notice');

class _Notice {
  _Notice(this.message, this.isError, {required this.routeScoped});
  final String message;
  final bool isError;
  bool routeScoped;
}

void showAppError(BuildContext context, String message) =>
    _showFromRoute(context, message, isError: true);

void showAppMessage(BuildContext context, String message) =>
    _showFromRoute(context, message, isError: false);

void showAppErrorWithMessenger(
  GlobalKey<ScaffoldMessengerState> messengerKey,
  String message,
) {
  final messenger = messengerKey.currentState;
  final context = messengerKey.currentContext;
  if (messenger == null || context == null) return;
  _showNotice(context, messenger, message, isError: true, routeScoped: false);
}

void clearAppNotice(ScaffoldMessengerState messenger) {
  if (_activeNotices[messenger] == null) return;
  _activeNotices[messenger] = null;
  messenger.removeCurrentSnackBar();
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
  if (messenger == null) return;
  _showNotice(context, messenger, message, isError: isError, routeScoped: true);
}

void _showNotice(
  BuildContext context,
  ScaffoldMessengerState messenger,
  String message, {
  required bool isError,
  required bool routeScoped,
}) {
  final previous = _activeNotices[messenger];
  if (previous != null) {
    if (previous.isError && !isError) return;
    if (previous.message == message && previous.isError == isError) {
      // A matching system error still outlives its originating screen.
      // Keep the existing visual item and its original dismissal timer.
      if (!routeScoped) previous.routeScoped = false;
      return;
    }
  }
  // Intentionally remove in place instead of asking Flutter to advance a
  // queue. The framework cancels the old timer synchronously here, including
  // for a zero-length animation when reduced motion is enabled.
  clearAppNotice(messenger);
  final notice = _Notice(message, isError, routeScoped: routeScoped);
  final colors = KgColors.of(context);
  final visible = messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.elevatedHigh,
      elevation: 2,
      showCloseIcon: isError,
      closeIconColor: colors.textPrimary,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.borderHighlight),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 16, 13),
      content: Row(
        children: [
          ExcludeSemantics(
            child: Icon(
              isError
                  ? CupertinoIcons.exclamationmark_circle
                  : CupertinoIcons.checkmark_circle,
              color: isError ? colors.error : colors.textMuted,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(color: colors.textPrimary)),
          ),
        ],
      ),
    ),
    snackBarAnimationStyle: MediaQuery.maybeDisableAnimationsOf(context) == true
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: KgMotion.fast,
            reverseDuration: KgMotion.fast,
          ),
  );
  _activeNotices[messenger] = notice;
  visible.closed.then((_) {
    if (identical(_activeNotices[messenger], notice)) {
      _activeNotices[messenger] = null;
    }
  });
}
