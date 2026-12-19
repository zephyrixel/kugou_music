import 'package:flutter/foundation.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/preferences/preference_store.dart';

abstract final class AudioCacheLimits {
  static const mebibyte = 1024 * 1024;
  static const stepBytes = 256 * mebibyte;
  static const minBytes = stepBytes;
  static const maxBytes = 8 * 1024 * mebibyte;
  static const defaultBytes = 1024 * mebibyte;

  static int normalize(int bytes) {
    final clamped = bytes.clamp(minBytes, maxBytes);
    final steps = ((clamped - minBytes) / stepBytes).round();
    return minBytes + steps * stepBytes;
  }
}

enum GlassRendering { automatic, standard, premium }

class AppSettings {
  const AppSettings({
    this.defaultPlaybackQuality = AudioQuality.standard,
    this.defaultDownloadQuality = AudioQuality.standard,
    this.downloadWifiOnly = true,
    this.audioCacheMaxBytes = AudioCacheLimits.defaultBytes,
    this.reduceTransparency = false,
    this.glassRendering = GlassRendering.automatic,
  });

  final AudioQuality defaultPlaybackQuality;
  final AudioQuality defaultDownloadQuality;
  final bool downloadWifiOnly;
  final int audioCacheMaxBytes;
  final bool reduceTransparency;
  final GlassRendering glassRendering;

  AppSettings copyWith({
    AudioQuality? defaultPlaybackQuality,
    AudioQuality? defaultDownloadQuality,
    bool? downloadWifiOnly,
    int? audioCacheMaxBytes,
    bool? reduceTransparency,
    GlassRendering? glassRendering,
  }) => AppSettings(
    defaultPlaybackQuality:
        defaultPlaybackQuality ?? this.defaultPlaybackQuality,
    defaultDownloadQuality:
        defaultDownloadQuality ?? this.defaultDownloadQuality,
    downloadWifiOnly: downloadWifiOnly ?? this.downloadWifiOnly,
    audioCacheMaxBytes: audioCacheMaxBytes ?? this.audioCacheMaxBytes,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    glassRendering: glassRendering ?? this.glassRendering,
  );
}

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._(this._store, this._settings);

  static final _qualityKey = PreferenceKey<AudioQuality>(
    name: 'playback_default_quality',
    defaultValue: AudioQuality.standard,
    decode: _decodeQuality,
    encode: (value) => value.name,
  );
  static final _downloadQualityKey = PreferenceKey<AudioQuality>(
    name: 'download_default_quality',
    defaultValue: AudioQuality.standard,
    decode: _decodeQuality,
    encode: (value) => value.name,
  );

  static final _downloadWifiKey = PreferenceKey<bool>(
    name: 'download_wifi_only',
    defaultValue: true,
    decode: (value) => value is bool ? value : null,
    encode: (value) => value,
  );

  static final _audioCacheMaxBytesKey = PreferenceKey<int>(
    name: 'audio_cache_max_bytes',
    defaultValue: AudioCacheLimits.defaultBytes,
    decode: (value) => value is int ? AudioCacheLimits.normalize(value) : null,
    encode: AudioCacheLimits.normalize,
  );

  static final _transparencyKey = PreferenceKey<bool>(
    name: 'appearance_reduce_transparency',
    defaultValue: false,
    decode: (value) => value is bool ? value : null,
    encode: (value) => value,
  );

  static final _glassRenderingKey = PreferenceKey<GlassRendering>(
    name: 'appearance_glass_rendering',
    defaultValue: GlassRendering.automatic,
    decode: (value) => GlassRendering.values.asNameMap()[value],
    encode: (value) => value.name,
  );

  final PreferenceStore _store;
  AppSettings _settings;

  AppSettings get settings => _settings;

  static Future<AppSettingsController> create(PreferenceStore store) async {
    final quality = _readOrDefault(store, _qualityKey);
    final downloadQuality = _readOrDefault(store, _downloadQualityKey);
    final downloadWifi = _readOrDefault(store, _downloadWifiKey);
    final audioCacheMaxBytes = _readOrDefault(store, _audioCacheMaxBytesKey);
    final reduceTransparency = _readOrDefault(store, _transparencyKey);
    final glassRendering = _readOrDefault(store, _glassRenderingKey);
    return AppSettingsController._(
      store,
      AppSettings(
        defaultPlaybackQuality: await quality,
        defaultDownloadQuality: await downloadQuality,
        downloadWifiOnly: await downloadWifi,
        audioCacheMaxBytes: await audioCacheMaxBytes,
        reduceTransparency: await reduceTransparency,
        glassRendering: await glassRendering,
      ),
    );
  }

  Future<void> setReduceTransparency(bool reduce) async {
    if (_settings.reduceTransparency == reduce) return;
    await _store.write(_transparencyKey, reduce);
    _settings = _settings.copyWith(reduceTransparency: reduce);
    notifyListeners();
  }

  Future<void> setGlassRendering(GlassRendering rendering) async {
    if (_settings.glassRendering == rendering) return;
    await _store.write(_glassRenderingKey, rendering);
    _settings = _settings.copyWith(glassRendering: rendering);
    notifyListeners();
  }

  Future<void> setDefaultPlaybackQuality(AudioQuality quality) async {
    if (_settings.defaultPlaybackQuality == quality) return;
    await _store.write(_qualityKey, quality);
    _settings = _settings.copyWith(defaultPlaybackQuality: quality);
    notifyListeners();
  }

  Future<void> setDefaultDownloadQuality(AudioQuality quality) async {
    if (_settings.defaultDownloadQuality == quality) return;
    await _store.write(_downloadQualityKey, quality);
    _settings = _settings.copyWith(defaultDownloadQuality: quality);
    notifyListeners();
  }

  Future<void> setDownloadWifiOnly(bool value) async {
    if (_settings.downloadWifiOnly == value) return;
    await _store.write(_downloadWifiKey, value);
    _settings = _settings.copyWith(downloadWifiOnly: value);
    notifyListeners();
  }

  Future<void> setAudioCacheMaxBytes(int bytes) async {
    final normalized = AudioCacheLimits.normalize(bytes);
    if (_settings.audioCacheMaxBytes == normalized) return;
    await _store.write(_audioCacheMaxBytesKey, normalized);
    _settings = _settings.copyWith(audioCacheMaxBytes: normalized);
    notifyListeners();
  }
}

Future<T> _readOrDefault<T>(PreferenceStore store, PreferenceKey<T> key) async {
  try {
    return await store.read(key);
  } catch (_) {
    return key.defaultValue;
  }
}

AudioQuality? _decodeQuality(Object? value) {
  if (value is! String) return null;
  for (final quality in AudioQuality.values) {
    if (quality.name == value) return quality;
  }
  return null;
}
