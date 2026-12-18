import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/cache/artwork_cache.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';

/// Use one decoded source for the cover and its blurred backdrop.
ImageProvider<Object>? playerArtworkSource(
  BuildContext context,
  MediaItem? item,
) {
  if (item == null) return null;
  final size = ArtworkCacheService.snapPixelSize(
    (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(480, 1080),
  );
  final uri = item.artUri;
  if (uri?.scheme == 'file') {
    return ResizeImage.resizeIfNeeded(
      size,
      null,
      FileImage(File.fromUri(uri!)),
    );
  }
  final url = normalizeArtworkUrl(uri?.toString(), size: size);
  if (url == null) return null;
  final cache = ArtworkCacheService.instance;
  return ResizeImage.resizeIfNeeded(
    size,
    null,
    CachedNetworkImageProvider(
      url,
      cacheManager: cache.manager,
      cacheKey: cache.cacheKey(
        url: url,
        cacheId: 'song:${item.id}',
        pixelSize: size,
      ),
    ),
  );
}

/// Both painters use the same transition. The bottom layer stays put until
/// the incoming layer covers it; two inverse opacities over black would dim
/// an otherwise unchanged background halfway through.
class PlayerArtworkFrames {
  const PlayerArtworkFrames({
    required this.shown,
    required this.outgoing,
    required this.reveal,
    required this.transitioning,
  });

  final ImageProvider<Object>? shown;
  final ImageProvider<Object>? outgoing;
  final Animation<double> reveal;
  final bool transitioning;

  Widget paint(
    Widget Function(ImageProvider<Object>?) layer, {
    bool opaque = false,
  }) {
    if (!transitioning) return layer(shown);
    if (!opaque && shown == null) {
      return FadeTransition(
        opacity: ReverseAnimation(reveal),
        child: layer(outgoing),
      );
    }
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        layer(outgoing),
        FadeTransition(opacity: reveal, child: layer(shown)),
      ],
    );
  }
}

/// The accepted first decoded frame starts the reveal; never delays the
/// playback state. A superseded request cannot publish a late image.
class PlayerArtworkReady extends StatefulWidget {
  const PlayerArtworkReady({
    super.key,
    required this.source,
    required this.builder,
  });

  final ImageProvider<Object>? source;
  final Widget Function(BuildContext, PlayerArtworkFrames) builder;

  @override
  State<PlayerArtworkReady> createState() => _PlayerArtworkReadyState();
}

class _PlayerArtworkReadyState extends State<PlayerArtworkReady>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: KgMotion.medium,
    value: 1,
  )..addStatusListener(_statusChanged);
  // Ease both ends so the decoded first frame does not start as a bright cut.
  late final _reveal = _controller.drive(CurveTween(curve: Curves.easeInOut));
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Object? _request;
  ImageProvider<Object>? _shown;
  ImageProvider<Object>? _outgoing;
  ({ImageProvider<Object>? source})? _queued;
  bool _started = false;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced && _controller.isAnimating) {
      if (_queued case final queued?) _shown = queued.source;
      _queued = null;
      _outgoing = null;
      _controller.stop();
    }
    if (!_started) _resolve(initial: true);
  }

  @override
  void didUpdateWidget(PlayerArtworkReady oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source) _resolve();
  }

  void _resolve({bool initial = false}) {
    _started = true;
    _detach();
    _queued = null;
    final source = widget.source;
    if (source == null) {
      _present(null);
      return;
    }
    final token = Object();
    _request = token;
    final stream = source.resolve(createLocalImageConfiguration(context));
    var adding = true;
    var completed = false;
    void deliver(ImageProvider<Object>? ready) {
      if (!mounted || _request != token || completed) return;
      completed = true;
      if (adding && initial) {
        // An already-decoded cover is available to a newly opened Hero route
        // immediately. A later source commit still gets the visual reveal.
        _shown = ready;
      } else if (adding) {
        _present(ready);
      } else {
        setState(() => _present(ready));
      }
    }

    final listener = ImageStreamListener((image, _) {
      image.dispose();
      deliver(source);
    }, onError: (_, _) => deliver(null));
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
    adding = false;
  }

  void _present(ImageProvider<Object>? next) {
    if (_reduced) {
      _shown = next;
      return;
    }
    if (_controller.isAnimating) {
      // Finish the already visible reveal, then begin with the latest decoded
      // request. In particular, do not promote a partially visible layer at
      // full strength on a fast second skip.
      _queued = next == _shown ? null : (source: next);
      return;
    }
    if (next == _shown) return;
    _outgoing = _shown;
    _shown = next;
    _controller.forward(from: 0);
  }

  void _statusChanged(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() {
      _outgoing = null;
      if (_queued case final queued?) {
        _queued = null;
        _present(queued.source);
      }
    });
  }

  void _detach() {
    _request = null;
    if (_listener case final listener?) _stream?.removeListener(listener);
    _listener = null;
    _stream = null;
  }

  @override
  void dispose() {
    _detach();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    PlayerArtworkFrames(
      shown: _shown,
      outgoing: _outgoing,
      reveal: _reveal,
      transitioning: _controller.isAnimating,
    ),
  );
}
