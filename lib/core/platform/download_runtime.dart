import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/downloads/download_manager.dart';
import 'package:kgmusic/core/preferences/app_settings.dart';

/// Android owns the Wi-Fi signal and a short-lived notification service;
/// storage and the task queue remain platform-independent.
class DownloadRuntime with WidgetsBindingObserver {
  DownloadRuntime(this.manager, this.preferences);

  final DownloadManager manager;
  final AppSettingsController preferences;
  static const _methods = MethodChannel('kgmusic/download_runtime');
  static const _network = EventChannel('kgmusic/download_network');
  StreamSubscription<Object?>? _netChanges;
  StreamSubscription<bool>? _workerChanges;
  bool _wifi = false;
  bool _busy = false;
  bool _closed = false;
  Future<void> _service = Future.value();

  Future<void> start() async {
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.addObserver(this);
    _methods.setMethodCallHandler((call) async {
      if (call.method == 'backgroundStopped' && _busy && !_closed) {
        manager.setBackgroundAvailable(false);
      }
    });
    preferences.addListener(_policy);
    _workerChanges = manager.activity.listen((busy) {
      _busy = busy;
      _notifyService();
    });
    await _readNetwork();
    _netChanges = _network.receiveBroadcastStream().listen(
      (value) {
        _wifi = value == true;
        _policy();
      },
      onError: (Object _) {
        _wifi = false;
        _policy();
      },
    );
  }

  Future<void> _readNetwork() async {
    try {
      _wifi = await _methods.invokeMethod<bool>('wifiOrEthernet') ?? false;
    } on PlatformException {
      _wifi = false;
    } on MissingPluginException {
      _wifi = false;
    }
    await _applyPolicy();
  }

  void _policy() => unawaited(_applyPolicy().catchError((Object _) {}));

  Future<void> _applyPolicy() => manager.setNetworkAllowed(
    _wifi || !preferences.settings.downloadWifiOnly,
  );

  void _notifyService() {
    final requested = _busy && !_closed;
    _service = _service.then((_) async {
      if (requested && _closed) return;
      try {
        final started = await _methods.invokeMethod<bool>(
          'setActive',
          requested,
        );
        manager.setBackgroundAvailable(requested ? started == true : null);
      } on PlatformException {
        manager.setBackgroundAvailable(requested ? false : null);
      } on MissingPluginException {
        manager.setBackgroundAvailable(requested ? false : null);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_closed) {
      unawaited(_readNetwork().catchError((Object _) {}));
      _notifyService();
    }
  }

  Future<void> dispose() async {
    _closed = true;
    if (!Platform.isAndroid) return;
    WidgetsBinding.instance.removeObserver(this);
    _methods.setMethodCallHandler(null);
    preferences.removeListener(_policy);
    await _netChanges?.cancel();
    await _workerChanges?.cancel();
    _notifyService();
    await _service;
  }
}
