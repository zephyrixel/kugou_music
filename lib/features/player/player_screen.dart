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
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_backdrop.dart';
import 'package:kgmusic/features/player/player_control_deck.dart';
import 'package:kgmusic/features/player/player_issue_notice.dart';
import 'package:kgmusic/features/player/player_media_builder.dart';
import 'package:kgmusic/features/player/player_pane.dart';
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
            extendBodyBehindAppBar: true,
            appBar: glass.GlassAppBar(
              surfaceStyle: glass.GlassAppBarSurfaceStyle.transparent,
              toolbarHeight: 48,
              centerTitle: true,
              title: const _PlayerGrabber(),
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
                      PlayerBackdrop(
                        handler: handler,
                        frames: frames,
                        base: hasPlayer
                            ? colors.elevatedHigh
                            : colors.background,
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
    final safe = MediaQuery.viewPaddingOf(context);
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
          final wide =
              constraints.maxWidth >= 620 &&
              constraints.maxWidth > constraints.maxHeight;
          final roomy = constraints.maxHeight >= 680 && !textLarge;
          final immersive = !wide && roomy && pane == PlayerPane.artwork;
          final headerPadding = safe.top + 44;
          const wideBottomPadding = 10.0;
          final wideHeight =
              constraints.maxHeight - headerPadding - wideBottomPadding;
          final lyricsBesideArtwork =
              wide &&
              pane == PlayerPane.lyrics &&
              !textLarge &&
              constraints.maxWidth >= 720 &&
              wideHeight >= 280;
          final compactLyrics = lyricsBesideArtwork && wideHeight < 432;
          PlayerVisual buildVisual(
            PlayerPane target, {
            bool showPanelArtwork = true,
            double artworkInset = 19,
          }) => PlayerVisual(
            handler: handler,
            item: item,
            frames: frames,
            requestedArtwork: requestedArtwork,
            song: song,
            pane: target,
            immersive: immersive,
            lyricsKey: lyricsKey,
            showPanelArtwork: showPanelArtwork,
            artworkInset: artworkInset,
          );
          final visual = buildVisual(
            pane,
            showPanelArtwork: !lyricsBesideArtwork,
          );
          final controls = PlayerTransitionControls(
            key: controlsKey,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 18 : 26,
                6,
                wide ? 18 : 26,
                roomy ? 18 : 8,
              ),
              child: PlayerControlDeck(
                handler: handler,
                item: item,
                song: song,
                pane: pane,
                onPaneChanged: onPaneChanged,
                compact: !roomy,
                showTrackHeading: pane == PlayerPane.artwork,
                feedback: issue == null
                    ? _PlayerMessageBanner(handler: handler)
                    : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: PlayerIssueNotice(
                          handler: handler,
                          issue: issue,
                        ),
                      ),
              ),
            ),
          );
          if (wide && (pane != PlayerPane.lyrics || lyricsBesideArtwork)) {
            final controlsWidth = (constraints.maxWidth * 0.43).clamp(
              280.0,
              510.0,
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                headerPadding,
                18,
                wideBottomPadding,
              ),
              child: Row(
                children: lyricsBesideArtwork
                    ? [
                        SizedBox(
                          width: controlsWidth,
                          child: Column(
                            children: [
                              Expanded(
                                child: buildVisual(
                                  PlayerPane.artwork,
                                  artworkInset: compactLyrics ? 6 : 19,
                                ),
                              ),
                              // Only the transport scrolls when this column is
                              // short; the pane actions keep their full height.
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight:
                                      wideHeight -
                                      (compactLyrics ? wideHeight * 0.31 : 162),
                                ),
                                child: controls,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: KgSpacing.md),
                        Expanded(child: visual),
                      ]
                    : [
                        Expanded(child: visual),
                        SizedBox(
                          width: controlsWidth,
                          child: Center(child: controls),
                        ),
                      ],
              ),
            );
          }
          if (!roomy || wide) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(top: headerPadding),
              child: Column(
                children: [
                  SizedBox(
                    height: pane == PlayerPane.artwork ? 230 : 368,
                    child: visual,
                  ),
                  controls,
                ],
              ),
            );
          }
          return Column(
            children: [
              if (!immersive) SizedBox(height: headerPadding),
              Expanded(child: visual),
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _PlayerMessageBanner extends StatelessWidget {
  const _PlayerMessageBanner({required this.handler});
  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: handler.messages,
    builder: (context, snapshot) {
      final message = snapshot.data;
      if (message == null || message.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: KgSpacing.xs),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: KgColors.of(context).warning,
          ),
        ),
      );
    },
  );
}
