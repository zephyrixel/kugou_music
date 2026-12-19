import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/core/widgets/artwork_backdrop.dart';

typedef PlayerAmbienceKey = ({
  ImageProvider<Object> source,
  Size size,
  double pixelRatio,
  Color base,
});

final playerAmbienceCacheProvider = Provider<PlayerAmbienceCache>((ref) {
  final cache = PlayerAmbienceCache();
  ref.onDispose(cache.dispose);
  return cache;
});

typedef _Request = ({
  PlayerAmbienceKey key,
  ImageConfiguration configuration,
  bool Function() canStart,
  int generation,
});

/// A single full-resolution surface for the current track. The widget that
/// displays it holds its own image handle, so eviction cannot interrupt a fade.
class PlayerAmbienceCache with WidgetsBindingObserver {
  PlayerAmbienceCache() {
    WidgetsBinding.instance.addObserver(this);
  }

  // Keep allocation bounded. Oversized viewports paint the exact live effect,
  // rather than using a reduced-resolution background.
  static const _maxPixels = 5000000;
  PlayerAmbienceKey? _target;
  ({PlayerAmbienceKey key, ui.Image image})? _ready;
  _Request? _queued;
  int _generation = 0;
  bool _busy = false;
  bool _disposed = false;

  /// A cached bitmap must not freeze an animated GIF, WebP, or APNG. Ask
  /// Flutter's codec for its frame count rather than trusting a URL suffix.
  /// No animation frame is requested from this metadata-only codec.
  static Future<bool> isStillLocalCover(Uri uri) async {
    if (uri.scheme != 'file') return false;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      final file = File.fromUri(uri);
      // Treat very large/unknown inputs as live instead of making a second
      // expensive read while preparing an optional optimization.
      if (await file.length() > 12 * 1024 * 1024) return false;
      buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      codec = await descriptor.instantiateCodec(
        targetWidth: 1,
        targetHeight: 1,
      );
      return codec.frameCount == 1;
    } catch (_) {
      return false;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  void retain(PlayerAmbienceKey? key) {
    if (_disposed || _target == key) return;
    _target = key;
    _generation++;
    _queued = null;
    _ready?.image.dispose();
    _ready = null;
  }

  void drop(PlayerAmbienceKey key) {
    if (_target == key) retain(null);
  }

  bool contains(PlayerAmbienceKey key) => _ready?.key == key;

  /// The caller owns the returned handle, not the underlying cache entry.
  ui.Image? acquire(PlayerAmbienceKey key) =>
      contains(key) ? _ready!.image.clone() : null;

  @override
  void didHaveMemoryPressure() => retain(null);

  void warm(
    PlayerAmbienceKey key,
    ImageConfiguration configuration, {
    required bool Function() canStart,
  }) {
    final pixelSize = key.size * key.pixelRatio;
    if (_disposed ||
        _target != key ||
        contains(key) ||
        pixelSize.isEmpty ||
        !pixelSize.isFinite ||
        pixelSize.width.ceil() * pixelSize.height.ceil() > _maxPixels ||
        !canStart()) {
      return;
    }
    _queued = (
      key: key,
      configuration: configuration,
      canStart: canStart,
      generation: _generation,
    );
    if (!_busy) unawaited(_drain());
  }

  bool _owns(_Request request) =>
      !_disposed && request.generation == _generation;

  Future<void> _drain() async {
    _busy = true;
    try {
      while (_queued != null) {
        final request = _queued!;
        _queued = null;
        if (!_owns(request) || contains(request.key) || !request.canStart()) {
          continue;
        }
        ui.Image? source;
        try {
          final key = request.key;
          source = await _firstFrame(key.source, request.configuration);
          // File decoding may finish after a new track or a navigation tap.
          // Never start a heavy render during that animation.
          if (source == null || !_owns(request) || !request.canStart()) {
            continue;
          }
          final bitmap = await ArtworkBackdrop.rasterize(
            image: source,
            base: key.base,
            size: key.size,
            pixelRatio: key.pixelRatio,
          );
          if (_owns(request)) {
            _ready = (key: key, image: bitmap);
          } else {
            bitmap.dispose();
          }
        } catch (_) {
          // This is speculative. A decode, renderer, or allocation failure
          // leaves the original live backdrop available at its original size.
        } finally {
          source?.dispose();
        }
      }
    } finally {
      _busy = false;
    }
  }

  static Future<ui.Image?> _firstFrame(
    ImageProvider<Object> provider,
    ImageConfiguration configuration,
  ) async {
    final result = Completer<ui.Image?>();
    final stream = provider.resolve(configuration);
    var listening = true;
    final listener = ImageStreamListener(
      (info, _) {
        if (listening && !result.isCompleted) {
          result.complete(info.image.clone());
        }
        info.dispose();
      },
      onError: (_, _) {
        if (listening && !result.isCompleted) result.complete(null);
      },
    );
    try {
      stream.addListener(listener);
      return await result.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
    } finally {
      listening = false;
      stream.removeListener(listener);
    }
  }

  void dispose() {
    retain(null);
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
  }
}
