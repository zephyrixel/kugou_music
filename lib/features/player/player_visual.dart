import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/player/lyrics/lyrics_panel.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_control_deck.dart';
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
    this.showPanelArtwork = true,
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
  final bool showPanelArtwork;
  final double artworkInset;

  @override
  Widget build(BuildContext context) => KgStateTransition(
    // A live lyric scroll can move to another responsive layout. Do not
    // retain its outgoing global key if the user quickly reopens the pane.
    retainOutgoing: pane != PlayerPane.lyrics,
    child: KeyedSubtree(
      key: ValueKey(pane),
      child: switch (pane) {
        PlayerPane.artwork => PlayerDismissRegion(
          child: _PlayerArtwork(
            item: item,
            frames: frames,
            requested: requestedArtwork,
            immersive: immersive,
            inset: artworkInset,
          ),
        ),
        PlayerPane.lyrics => _panel(
          song == null
              ? const Center(child: Text('暂无歌词'))
              : LyricsPanel(
                  key: lyricsKey,
                  song: song!,
                  positionStream: handler.positionStream,
                  onSeek: handler.seek,
                  initialPosition: handler.position,
                ),
        ),
        PlayerPane.queue => _panel(
          PlayerQueuePanel(handler: handler, inline: true),
        ),
      },
    ),
  );

  Widget _panel(Widget child) => _PlayerPanel(
    handler: handler,
    item: item!,
    song: song,
    showArtwork: showPanelArtwork,
    child: child,
  );
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.handler,
    required this.item,
    required this.song,
    required this.showArtwork,
    required this.child,
  });

  final MusicAudioHandler handler;
  final MediaItem item;
  final Song? song;
  final bool showArtwork;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 3, 24, 10),
        child: PlayerTrackHeading(
          handler: handler,
          item: item,
          song: song,
          compact: true,
          leading: showArtwork
              ? SongArtwork(
                  url: item.artUri?.toString(),
                  cacheId: 'song:${item.id}',
                  size: 52,
                  radius: 9,
                )
              : null,
        ),
      ),
      Expanded(child: child),
    ],
  );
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
      Widget artwork(double radius) => SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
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
        ),
      );

      final cover = immersive
          ? _ArtworkEdgeFade(strength: 1, child: artwork(0))
          : artwork(15);
      // A thumbnail for the newly selected song must not pick up the still
      // visible, previous cover while the new image is decoding.
      if (item == null || (frames.shown != null && frames.shown != requested)) {
        return immersive ? cover : Center(child: cover);
      }
      final routeProgress = immersive
          ? ModalRoute.of(context)?.animation
          : null;
      final playerTheme = immersive ? Theme.of(context) : null;
      final hero = Hero(
        tag: 'player-artwork:${item.id}',
        transitionOnUserGestures: true,
        createRectTween: (begin, end) =>
            MaterialRectCenterArcTween(begin: begin, end: end),
        flightShuttleBuilder: immersive
            ? (context, animation, direction, from, to) {
                // Keep the route animation as the geometric source of truth
                // when a drag takes over or cancels a Hero flight.
                final progress = routeProgress ?? animation;
                return Theme(
                  data: playerTheme!,
                  child: AnimatedBuilder(
                    animation: progress,
                    builder: (context, _) {
                      final t = progress.value.clamp(0.0, 1.0);
                      return _ArtworkEdgeFade(
                        strength: t,
                        child: artwork(KgRadii.dockArtwork * (1 - t)),
                      );
                    },
                  ),
                );
              }
            : null,
        child: cover,
      );
      if (immersive) return hero;
      return Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: frames.shown == null ? null : KgShadows.artwork,
          ),
          child: hero,
        ),
      );
    },
  );
}

class _ArtworkEdgeFade extends StatelessWidget {
  const _ArtworkEdgeFade({required this.strength, required this.child});

  final double strength;
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    key: const ValueKey('immersive-artwork-fade'),
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white,
        Colors.white,
        Colors.white.withValues(alpha: 1 - strength),
      ],
      stops: const [0, 0.70, 1],
    ).createShader(rect),
    child: child,
  );
}
