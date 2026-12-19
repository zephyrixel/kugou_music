import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Requests immersive top chrome for the live Android player only.
class PlayerStatusBar extends StatefulWidget {
  const PlayerStatusBar({super.key, required this.child});

  final Widget child;

  @override
  State<PlayerStatusBar> createState() => _PlayerStatusBarState();
}

class _PlayerStatusBarState extends State<PlayerStatusBar>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('kgmusic/player_status_bar');
  static int _nextOwner = 0;
  final int _owner = ++_nextOwner;
  bool _hidden = false;

  final bool _supported =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_supported) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hidden =
        _supported &&
        ModalRoute.isCurrentOf(context) == true &&
        MediaQuery.orientationOf(context) == Orientation.landscape &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    if (_hidden != hidden) {
      _hidden = hidden;
      unawaited(_request(hidden));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A cached Flutter engine can outlive its Android Activity.
    if (_hidden && state == AppLifecycleState.resumed) {
      unawaited(_request(true));
    }
  }

  Future<void> _request(bool hidden) async {
    try {
      await _channel.invokeMethod<void>('setHidden', [_owner, hidden]);
    } on MissingPluginException {
      // A Flutter test or engine without the Android window channel.
    } on PlatformException catch (error) {
      debugPrint('Could not set player status bar visibility: ${error.code}');
    }
  }

  @override
  void dispose() {
    if (_supported) WidgetsBinding.instance.removeObserver(this);
    if (_hidden) unawaited(_request(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
