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
import 'package:kgmusic/features/player/player_control_deck.dart';
import 'package:kgmusic/features/player/player_pane.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';

class PlayerVisual extends StatelessWidget {
  const PlayerVisual({
    super.key,
    required this.handler,
    required this.item,
    required this.song,
    required this.pane,
    required this.immersive,
  });

  final MusicAudioHandler handler;
  final MediaItem item;
  final Song? song;
  final PlayerPane pane;
  final bool immersive;

  @override
  Widget build(BuildContext context) => KgStateTransition(
    child: KeyedSubtree(
      key: ValueKey(pane),
      child: switch (pane) {
        PlayerPane.artwork => PlayerDismissRegion(
          child: _PlayerArtwork(item: item, immersive: immersive),
        ),
        PlayerPane.lyrics => _PlayerPanel(
          handler: handler,
          item: item,
          song: song,
          child: song == null
              ? const Center(child: Text('暂无歌词'))
              : LyricsPanel(
                  song: song!,
                  positionStream: handler.positionStream,
                  onSeek: handler.seek,
                  initialPosition: handler.position,
                ),
        ),
        PlayerPane.queue => _PlayerPanel(
          handler: handler,
          item: item,
          song: song,
          child: PlayerQueuePanel(handler: handler, inline: true),
        ),
      },
    ),
  );
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.handler,
    required this.item,
    required this.song,
    required this.child,
  });

  final MusicAudioHandler handler;
  final MediaItem item;
  final Song? song;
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
          leading: SongArtwork(
            url: item.artUri?.toString(),
            cacheId: 'song:${item.id}',
            size: 52,
            radius: 9,
          ),
        ),
      ),
      Expanded(child: child),
    ],
  );
}

class _PlayerArtwork extends StatelessWidget {
  const _PlayerArtwork({required this.item, required this.immersive});
  final MediaItem item;
  final bool immersive;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final edge = math.max(
        1.0,
        math.min(constraints.maxWidth, constraints.maxHeight) - 38,
      );
      final canFill = immersive && item.artUri != null;
      final width = canFill ? constraints.maxWidth : edge;
      final height = canFill ? constraints.maxHeight : edge;
      final cover = Hero(
        tag: 'player-artwork:${item.id}',
        transitionOnUserGestures: true,
        createRectTween: (begin, end) =>
            MaterialRectCenterArcTween(begin: begin, end: end),
        child: AnimatedSwitcher(
          duration: KgMotion.resolve(context, KgMotion.medium),
          layoutBuilder: (child, previous) =>
              Stack(fit: StackFit.passthrough, children: [...previous, ?child]),
          child: SongArtwork(
            key: ValueKey(item.id),
            url: item.artUri?.toString(),
            cacheId: 'song:${item.id}',
            size: width,
            displayHeight: height,
            radius: canFill ? 0 : 15,
          ),
        ),
      );
      if (canFill) {
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white, Colors.transparent],
            stops: [0, 0.70, 1],
          ).createShader(rect),
          child: cover,
        );
      }
      return Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: KgShadows.artwork,
          ),
          child: cover,
        ),
      );
    },
  );
}
