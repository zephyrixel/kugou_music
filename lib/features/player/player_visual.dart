import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_pane.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';

class PlayerVisual extends StatelessWidget {
  const PlayerVisual({
    super.key,
    required this.handler,
    required this.item,
    required this.frames,
    required this.requestedArtwork,
    required this.song,
    required this.pane,
    required this.immersive,
    this.lyricsKey,
    this.artworkInset = 19,
  });

  final MusicAudioHandler handler;
  final MediaItem? item;
  final PlayerArtworkFrames frames;
  final ImageProvider<Object>? requestedArtwork;
  final Song? song;
  final PlayerPane pane;
  final bool immersive;
  final GlobalKey? lyricsKey;
  final double artworkInset;

  @override
  Widget build(BuildContext context) => switch (pane) {
    PlayerPane.artwork => PlayerDismissRegion(
      child: _PlayerArtwork(
        item: item,
        frames: frames,
        requested: requestedArtwork,
        immersive: immersive,
        inset: artworkInset,
      ),
    ),
    PlayerPane.lyrics =>
      song == null
          ? const Center(child: Text('暂无歌词'))
          : LyricsPanel(
              key: lyricsKey,
              song: song!,
              positionStream: handler.positionStream,
              onSeek: handler.seek,
              initialPosition: handler.position,
            ),
    PlayerPane.queue => PlayerQueuePanel(handler: handler, inline: true),
  };
}

class _PlayerArtwork extends StatelessWidget {
  const _PlayerArtwork({
    required this.item,
    required this.frames,
    required this.requested,
    required this.immersive,
    required this.inset,
  });

  final MediaItem? item;
  final PlayerArtworkFrames frames;
  final ImageProvider<Object>? requested;
  final bool immersive;
  final double inset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final item = this.item;
      final edge = math.max(
        1.0,
        math.min(constraints.maxWidth, constraints.maxHeight) - 2 * inset,
      );
      final width = immersive ? constraints.maxWidth : edge;
      final height = immersive ? constraints.maxHeight : edge;
      final artwork = SizedBox(
        width: width,
        height: height,
        child: frames.paint(
          (image) => image == null
              ? const SizedBox.expand()
              : Image(
                  image: image,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.expand(),
                ),
        ),
      );
      final cover = PlayerCoverFlight(
        key: ValueKey('player-cover:${item?.id}'),
        songId: item != null && frames.shown == requested && requested != null
            ? item.id
            : null,
        child: RepaintBoundary(
          child: immersive
              ? _ArtworkEdgeFade(child: artwork)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: artwork,
                ),
        ),
      );
      if (immersive) return cover;
      return Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: frames.shown == null ? null : KgShadows.artwork,
          ),
          child: cover,
        ),
      );
    },
  );
}

/// A retained image, painted in the normal pane stack under the live title,
/// grabber and transport. The dock is hidden only while this copy owns it.
class PlayerCoverFlight extends StatefulWidget {
  const PlayerCoverFlight({
    super.key,
    required this.songId,
    required this.child,
  });

  final String? songId;
  final Widget child;

  @override
  State<PlayerCoverFlight> createState() => _PlayerCoverFlightState();
}

class _PlayerCoverFlightState extends State<PlayerCoverFlight> {
  Animation<double>? _progress;
  PlayerDockScene? _scene;
  bool _handoffQueued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final progress = ModalRoute.of(context)?.animation;
    final next = PlayerDockScene.of(context);
    final previous = _scene;
    final routeChanged = _progress != progress;
    if (routeChanged) {
      _progress?.removeListener(_handoff);
      _progress = progress;
      _progress?.addListener(_handoff);
    }
    _scene = next;
    if (routeChanged ||
        previous?.anchor != next?.anchor ||
        previous?.viewport != next?.viewport) {
      _handoff();
    }
  }

  @override
  void didUpdateWidget(PlayerCoverFlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId) _handoff();
  }

  void _handoff() {
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // The mini player belongs to another route; never notify it from build.
      if (!_handoffQueued) {
        _handoffQueued = true;
        scheduler.addPostFrameCallback((_) {
          _handoffQueued = false;
          if (mounted) _handoff();
        });
      }
      return;
    }
    final scene = _scene;
    final dock = scene?.anchor;
    if (scene == null || dock == null) return;
    final id = widget.songId;
    final open = _progress?.value ?? 1;
    if (id != null &&
        open > 0 &&
        open < 1 &&
        dock.resolveArtwork(scene.viewport, id) != null) {
      dock.showFlight(this, id);
    } else {
      dock.endFlight(this);
    }
  }

  @override
  void dispose() {
    _progress?.removeListener(_handoff);
    final dock = _scene?.anchor;
    if (dock != null) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => dock.endFlight(this),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scene;
    final id = widget.songId;
    final source = id == null || scene == null
        ? null
        : scene.anchor?.resolveArtwork(scene.viewport, id);
    if (scene == null || source == null) {
      return PlayerDockFade(child: widget.child);
    }
    return _DockCoverProjection(
      scene: scene,
      source: source,
      child: widget.child,
    );
  }
}

/// Retain the full-size picture; change only where it is composited. A uniform
/// cover transform preserves aspect ratio and keeps landscape art undistorted.
class _DockCoverProjection extends SingleChildRenderObjectWidget {
  const _DockCoverProjection({
    required this.scene,
    required this.source,
    required super.child,
  });

  final PlayerDockScene scene;
  final Rect source;

  @override
  _RenderDockCover createRenderObject(BuildContext context) =>
      _RenderDockCover(scene, source);

  @override
  void updateRenderObject(BuildContext context, _RenderDockCover renderObject) {
    renderObject.update(scene, source);
  }
}

class _RenderDockCover extends RenderProxyBox {
  _RenderDockCover(this._scene, this._source);
  PlayerDockScene _scene;
  Rect _source;
  final _clip = LayerHandle<ClipRRectLayer>();
  final _transform = LayerHandle<TransformLayer>();

  void update(PlayerDockScene scene, Rect source) {
    if (_scene == scene && _source == source) return;
    _scene = scene;
    _source = source;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final open = _scene.open;
    final stage = _scene.surface.currentContext?.findRenderObject();
    if (open <= 0 || open >= 1 || size.isEmpty || stage == null) {
      _clearFlightLayers();
      if (open > 0 && !size.isEmpty) super.paint(context, offset);
      return;
    }
    final origin = localToGlobal(Offset.zero, ancestor: stage);
    final frame = _scene.frame;
    final resting = (origin - Offset(0, frame.top)) & size;
    final dock = _scene.dock;
    final target =
        (dock == null
                ? Rect.lerp(_source, resting, open)!
                : Rect.lerp(
                    _source.shift(-dock.topLeft),
                    resting,
                    open,
                  )!.shift(frame.topLeft))
            .shift(-origin);
    final scale = math.max(
      target.width / size.width,
      target.height / size.height,
    );
    final translation =
        target.center - (Offset(size.width, size.height) * scale / 2);
    final matrix = Matrix4.translationValues(translation.dx, translation.dy, 0)
      ..scaleByDouble(scale, scale, 1, 1);
    _clip.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      target,
      RRect.fromRectAndRadius(
        target,
        Radius.circular(KgRadii.dockArtwork * (1 - open)),
      ),
      (context, offset) {
        _transform.layer = context.pushTransform(
          needsCompositing,
          offset,
          matrix,
          super.paint,
          oldLayer: _transform.layer,
        );
      },
      oldLayer: _clip.layer,
    );
  }

  void _clearFlightLayers() {
    _clip.layer = null;
    _transform.layer = null;
  }

  @override
  void dispose() {
    _clearFlightLayers();
    super.dispose();
  }
}

class _ArtworkEdgeFade extends StatelessWidget {
  const _ArtworkEdgeFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    key: const ValueKey('immersive-artwork-fade'),
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
      stops: [0, 0.70, 1],
    ).createShader(rect),
    child: child,
  );
}
