import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/delegated_transition_page.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_ambience_cache.dart';
import 'package:kgmusic/features/player/player_backdrop.dart';
import 'package:kgmusic/features/player/player_control_deck.dart';
import 'package:kgmusic/features/player/player_issue_notice.dart';
import 'package:kgmusic/features/player/player_media_builder.dart';
import 'package:kgmusic/features/player/player_pane.dart';
import 'package:kgmusic/features/player/player_pane_viewport.dart';
import 'package:kgmusic/features/player/player_visual.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  PlayerPane _pane = PlayerPane.artwork;
  // Reparent the live lyrics and controls when the available space changes,
  // rather than resetting a user's lyric scroll or the transport's focus.
  final _lyricsKey = GlobalKey();
  final _controlsKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);
    final ambience = ref.watch(playerAmbienceCacheProvider);
    final outerTheme = Theme.of(context);
    final dark = buildKgTheme(brightness: Brightness.dark);
    // An immersive player always uses legible light glyphs above the artwork.
    final font = outerTheme.textTheme.bodyMedium?.fontFamily;
    return Theme(
      data: font == null
          ? dark
          : dark.copyWith(
              textTheme: dark.textTheme.apply(fontFamily: font),
              primaryTextTheme: dark.primaryTextTheme.apply(fontFamily: font),
            ),
      child: CupertinoTheme(
        // Library menus resolve their label ink through CupertinoTheme.
        // Keep it matched to the always-dark immersive player.
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: kgSystemUiOverlayStyle,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            appBar: glass.GlassAppBar(
              surfaceStyle: glass.GlassAppBarSurfaceStyle.transparent,
              toolbarHeight: 48,
              centerTitle: true,
              title: const PlayerDockFade(child: _PlayerGrabber()),
            ),
            body: PlayerMediaBuilder(
              handler: handler,
              builder: (context, item, preparing, issue) {
                final hasPlayer = item != null || preparing;
                final colors = KgColors.of(context);
                final source = playerArtworkSource(context, item);
                return PlayerArtworkReady(
                  source: source,
                  builder: (context, frames) => Stack(
                    fit: StackFit.expand,
                    children: [
                      PlayerDockFade(
                        child: PlayerBackdrop(
                          handler: handler,
                          frames: frames,
                          ambience: ambience,
                          base: hasPlayer
                              ? colors.elevatedHigh
                              : colors.background,
                        ),
                      ),
                      if (hasPlayer)
                        _PlayerContent(
                          handler: handler,
                          item: item,
                          issue: issue,
                          frames: frames,
                          requestedArtwork: source,
                          pane: item == null ? PlayerPane.artwork : _pane,
                          lyricsKey: _lyricsKey,
                          controlsKey: _controlsKey,
                          onPaneChanged: (pane) => setState(() => _pane = pane),
                        )
                      else if (issue case final failure?)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: PlayerIssueNotice(
                              handler: handler,
                              issue: failure,
                            ),
                          ),
                        )
                      else
                        const Center(child: Text('暂无正在播放的歌曲')),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerGrabber extends StatelessWidget {
  const _PlayerGrabber();

  @override
  Widget build(BuildContext context) => PlayerDismissRegion(
    key: const ValueKey('player-grabber'),
    child: SizedBox(
      width: 112,
      height: 48,
      child: KgGlassAction(
        tooltip: '收起播放器',
        padding: EdgeInsets.zero,
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Center(
          child: SizedBox(
            width: 36,
            height: 4,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: Color(0xADFFFFFF),
                shape: StadiumBorder(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlayerContent extends StatelessWidget {
  const _PlayerContent({
    required this.handler,
    required this.item,
    required this.issue,
    required this.frames,
    required this.requestedArtwork,
    required this.pane,
    required this.lyricsKey,
    required this.controlsKey,
    required this.onPaneChanged,
  });
  final MusicAudioHandler handler;
  final MediaItem? item;
  final PlaybackIssue? issue;
  final PlayerArtworkFrames frames;
  final ImageProvider<Object>? requestedArtwork;
  final PlayerPane pane;
  final GlobalKey lyricsKey;
  final GlobalKey controlsKey;
  final ValueChanged<PlayerPane> onPaneChanged;

  @override
  Widget build(BuildContext context) {
    // Scaffold reports the full app-bar reservation as body padding even
    // when the artwork extends behind it. viewPadding is not that boundary.
    final headerPadding = MediaQuery.paddingOf(context).top;
    final item = this.item;
    final issue = this.issue;
    final index = handler.currentIndex;
    final current = index >= 0 && index < handler.songs.length
        ? handler.songs[index]
        : null;
    final song = current?.id == item?.id ? current : null;
    final textLarge = MediaQuery.textScalerOf(context).scale(14) > 21;
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy = constraints.maxHeight >= 680 && !textLarge;
          const bottomPadding = 10.0;
          final availableHeight = math.max(
            0.0,
            constraints.maxHeight - headerPadding - bottomPadding,
          );
          // The window's orientation and usable width decide its structure.
          // Bar visibility, text scale and temporary height changes only
          // change what fits inside each landscape column.
          final split =
              MediaQuery.orientationOf(context) == Orientation.landscape &&
              constraints.maxWidth >= KgBreakpoints.mediumWidth;
          final immersive =
              roomy && constraints.maxHeight >= constraints.maxWidth;
          Widget heading({double queueVisibility = 0}) {
            final cover = !split && item != null
                ? _PlayerHeadingArtwork(
                    item: item,
                    size: immersive ? 64 : 52,
                    visibility: immersive ? queueVisibility : 1,
                  )
                : null;
            return PlayerDockFade(
              child: PlayerTrackHeading(
                handler: handler,
                item: item,
                song: song,
                compactness: split || !roomy ? 1 : queueVisibility,
                leading: cover,
                issue: issue,
              ),
            );
          }

          Widget visual(PlayerPane target) {
            final visual = PlayerVisual(
              handler: handler,
              item: item,
              frames: frames,
              requestedArtwork: requestedArtwork,
              song: song,
              pane: target,
              immersive: immersive && target == PlayerPane.artwork,
              lyricsKey: lyricsKey,
              artworkInset: split && availableHeight < 432 ? 6 : 19,
            );
            return target == PlayerPane.artwork
                ? visual
                : PlayerDockFade(child: visual);
          }

          final controls = PlayerTransitionControls(
            key: controlsKey,
            child: PlayerDockFade(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  split ? 18 : 26,
                  6,
                  split ? 18 : 26,
                  roomy ? 18 : 8,
                ),
                child: PlayerControlDeck(
                  handler: handler,
                  item: item,
                  song: song,
                  pane: pane,
                  onPaneChanged: onPaneChanged,
                  compact: !roomy,
                ),
              ),
            ),
          );
          final contents = PlayerPaneViewport(
            pane: pane,
            // The art occupies its own slot in a wide window.
            builder: (context, target) => split && target == PlayerPane.artwork
                ? const SizedBox.shrink()
                : visual(target),
          );
          if (split) {
            return Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                12,
                headerPadding,
                18,
                bottomPadding,
              ),
              child: _LandscapePlayerColumns(
                width: constraints.maxWidth,
                height: availableHeight,
                roomy: roomy,
                artwork: visual(PlayerPane.artwork),
                controls: controls,
                heading: heading(),
                pane: contents,
              ),
            );
          }
          if (!immersive) {
            return Padding(
              padding: EdgeInsets.only(top: headerPadding),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(26, 3, 26, 10),
                      child: heading(),
                    ),
                    SizedBox(height: 260, child: contents),
                    controls,
                  ],
                ),
              ),
            );
          }
          // Both modes lay out against the same viewport. Only the single
          // heading moves: changing its anchor cannot move the outgoing pane.
          const titleHeight = 74.0;
          return Column(
            children: [
              Expanded(
                child: PlayerPaneViewport(
                  pane: pane,
                  builder: (context, target) => target == PlayerPane.artwork
                      ? visual(target)
                      : Padding(
                          padding: EdgeInsets.only(
                            top: headerPadding + titleHeight,
                          ),
                          child: visual(target),
                        ),
                  overlay: (context, artworkVisibility, queueVisibility) =>
                      Padding(
                        key: const ValueKey('player-persistent-heading'),
                        padding: EdgeInsets.fromLTRB(26, headerPadding, 26, 0),
                        child: Align(
                          alignment: Alignment(0, 2 * artworkVisibility - 1),
                          child: heading(queueVisibility: queueVisibility),
                        ),
                      ),
                ),
              ),
              controls,
            ],
          );
        },
      ),
    );
  }
}

/// Scale the layout slot, not the resolved image: all pane transition frames
/// request the same small texture, and the large cover stays in its own pane.
class _PlayerHeadingArtwork extends StatelessWidget {
  const _PlayerHeadingArtwork({
    required this.item,
    required this.size,
    required this.visibility,
  });

  final MediaItem item;
  final double size;
  final double visibility;

  @override
  Widget build(BuildContext context) {
    if (visibility == 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.only(end: 12 * visibility),
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size * visibility,
          child: Opacity(
            opacity: visibility,
            child: FittedBox(
              child: SongArtwork(
                key: const ValueKey('player-heading-cover'),
                url: item.artUri?.toString(),
                cacheId: 'song:${item.id}',
                size: size,
                radius: 9,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LandscapePlayerColumns extends StatelessWidget {
  const _LandscapePlayerColumns({
    required this.width,
    required this.height,
    required this.roomy,
    required this.artwork,
    required this.controls,
    required this.heading,
    required this.pane,
  });

  final double width;
  final double height;
  final bool roomy;
  final Widget artwork;
  final Widget controls;
  final Widget heading;
  final Widget pane;

  @override
  Widget build(BuildContext context) {
    // Progress and time, the transport row, and the pane switches take
    // precedence over the cover. Optional volume remains scrollable.
    final timeHeight = MediaQuery.textScalerOf(context).scale(12) * 1.5;
    final playbackHeight =
        2 * 48.0 + timeHeight + (roomy ? 68 + 22 + 12 + 24 : 56 + 12 + 3 + 14);
    final scrolling = height < playbackHeight;
    final desiredCover = height < 432 ? height * .31 : 162.0;
    final coverFloor = math.min(
      desiredCover,
      math.max(0, height - playbackHeight),
    );
    final railHeight = scrolling ? playbackHeight : height;
    final left = SizedBox(
      height: railHeight,
      child: Column(
        children: [
          Expanded(child: artwork),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: railHeight - coverFloor),
            child: controls,
          ),
        ],
      ),
    );

    final headingPadding = EdgeInsets.fromLTRB(
      24,
      math.min(3, height * .1),
      24,
      math.min(10, height * .2),
    );
    return Row(
      children: [
        SizedBox(
          width: (width * .43).clamp(240.0, 510.0),
          child: scrolling
              ? SingleChildScrollView(
                  primary: false,
                  reverse: true,
                  physics: const ClampingScrollPhysics(),
                  child: left,
                )
              : left,
        ),
        const SizedBox(width: KgSpacing.md),
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: headingPadding,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.max(
                      0,
                      height * .6 - headingPadding.vertical,
                    ),
                  ),
                  child: SingleChildScrollView(
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    child: heading,
                  ),
                ),
              ),
              Expanded(child: pane),
            ],
          ),
        ),
      ],
    );
  }
}
