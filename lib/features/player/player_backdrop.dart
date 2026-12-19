import 'dart:async';
import 'dart:ui' as ui;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/artwork_backdrop.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_ambience_cache.dart';

/// Moves the ambience without rebuilding its contents per animation tick.
class PlayerBackdrop extends StatefulWidget {
  const PlayerBackdrop({
    super.key,
    required this.handler,
    required this.frames,
    required this.base,
    this.ambience,
  });

  final MusicAudioHandler handler;
  final PlayerArtworkFrames frames;
  final Color base;
  final PlayerAmbienceCache? ambience;

  @override
  State<PlayerBackdrop> createState() => _PlayerBackdropState();
}

class _PlayerBackdropState extends State<PlayerBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: KgMotion.ambient,
  );
  StreamSubscription<PlaybackState>? _subscription;
  late final AppLifecycleListener _lifecycle;
  Animation<double>? _routeAnimation;
  bool _playing = false;
  bool _visible = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _foreground = state == AppLifecycleState.resumed;
        _syncMotion();
      },
    );
    _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _playing = widget.handler.playbackState.value.playing;
    _subscription = widget.handler.playbackState.listen((state) {
      if (_playing == state.playing) return;
      _playing = state.playing;
      _syncMotion();
    });
  }

  @override
  void didUpdateWidget(PlayerBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handler != widget.handler) _listen();
    if (oldWidget.handler != widget.handler ||
        oldWidget.frames.shown != widget.frames.shown) {
      _syncMotion();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_routeAnimation != animation) {
      _routeAnimation?.removeStatusListener(_routeStatusChanged);
      _routeAnimation = animation;
      _routeAnimation?.addStatusListener(_routeStatusChanged);
    }
    _visible =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _syncMotion();
  }

  void _routeStatusChanged(AnimationStatus _) => _syncMotion();

  void _syncMotion() {
    // The route already moves the full-screen blur. Do not run a second
    // transform inside it until the route settles; keep the retained layer
    // stable through opening, dismissal and cancelled dismiss gestures.
    final routeSettled =
        _routeAnimation == null || _routeAnimation!.isCompleted;
    if (_playing &&
        _visible &&
        _foreground &&
        routeSettled &&
        widget.frames.shown != null) {
      if (!_motion.isAnimating) _motion.repeat(reverse: true);
    } else {
      _motion.stop();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _routeAnimation?.removeStatusListener(_routeStatusChanged);
    _lifecycle.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: AnimatedBuilder(
        animation: _motion,
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final ratio = MediaQuery.devicePixelRatioOf(context);
              final cache = widget.ambience;
              final base = widget.base;
              return widget.frames.paint((image) {
                if (image == null || cache == null) {
                  return ArtworkBackdrop(image: image, base: base);
                }
                final request = (
                  source: image,
                  size: size,
                  pixelRatio: ratio,
                  base: base,
                );
                return _PlayerAmbienceFrame(
                  key: ValueKey((cache, request)),
                  request: request,
                  cache: cache,
                );
              }, opaque: true);
            },
          ),
        ),
        builder: (context, child) => FractionalTranslation(
          translation: Offset(
            (_motion.value - 0.5) * 0.025,
            (_motion.value - 0.5) * 0.015,
          ),
          child: Transform.scale(scale: 1.06, child: child),
        ),
      ),
    ),
  );
}

/// Choose the backing once for this mounted frame. A late cache hit never
/// replaces a live blur midway through a flight or an artwork crossfade.
class _PlayerAmbienceFrame extends StatefulWidget {
  const _PlayerAmbienceFrame({
    required super.key,
    required this.request,
    required this.cache,
  });

  final PlayerAmbienceKey request;
  final PlayerAmbienceCache cache;

  @override
  State<_PlayerAmbienceFrame> createState() => _PlayerAmbienceFrameState();
}

class _PlayerAmbienceFrameState extends State<_PlayerAmbienceFrame> {
  late final ui.Image? _bitmap;

  @override
  void initState() {
    super.initState();
    _bitmap = widget.cache.acquire(widget.request);
  }

  @override
  void dispose() {
    _bitmap?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _bitmap == null
      ? ArtworkBackdrop(image: widget.request.source, base: widget.request.base)
      : RawImage(
          key: const ValueKey('player-ambience-cache'),
          image: _bitmap,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        );
}
