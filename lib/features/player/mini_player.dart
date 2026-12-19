import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/features/player/player_ambience_cache.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/player/player_artwork_frame.dart';
import 'package:kgmusic/features/player/player_metadata_swap.dart';
import 'package:kgmusic/features/player/player_media_builder.dart';
import 'package:kgmusic/features/player/player_playback_controls.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';
import 'package:kgmusic/features/player/track_swipe.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key, this.density = 0, this.dockAnchor});

  final double density;
  final PlayerDockAnchor? dockAnchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.watch(audioHandlerProvider);
    final ambience = ref.watch(playerAmbienceCacheProvider);
    return PlayerMediaBuilder(
      handler: handler,
      builder: (context, item, preparing, _) {
        if (item == null && !preparing) return const SizedBox.shrink();
        final hasTracks = item != null && handler.songs.isNotEmpty;
        final nextVisibility =
            1 - const Interval(0.20, 0.72).transform(density.clamp(0.0, 1.0));
        final nextInteractive = nextVisibility >= 0.86;
        return KgGlassPanel(
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: KgNavigation.miniPlayerHeight,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      58 + 52 * nextVisibility,
                      4,
                    ),
                    child: item == null
                        ? Align(
                            alignment: Alignment.centerLeft,
                            heightFactor: 1,
                            child: Text(
                              playerLoadingTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          )
                        : _MiniTrackInfo(
                            item: item,
                            dockAnchor: dockAnchor,
                            ambience: ambience,
                          ),
                  ),
                ),
              ),
              Positioned.fill(
                child: TrackSwipe(
                  onPrevious: playerCommand(handler, handler.skipToPrevious),
                  onNext: playerCommand(handler, handler.skipToNext),
                  child: GlassButton.custom(
                    key: const ValueKey('mini-player-open'),
                    style: GlassButtonStyle.transparent,
                    shape: const LiquidRoundedSuperellipse(borderRadius: 1000),
                    label: item == null
                        ? '打开播放器，正在准备歌曲'
                        : '打开播放器，${item.title}，${item.artist ?? '未知歌手'}',
                    onTap: () =>
                        openPlayer(GoRouter.of(context), dockContext: context),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 48,
                      child: _MiniTransport(
                        handler: handler,
                        preparing: preparing,
                      ),
                    ),
                    if (nextVisibility > 0)
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: nextVisibility,
                          child: ExcludeSemantics(
                            excluding: !nextInteractive,
                            child: ExcludeFocus(
                              excluding: !nextInteractive,
                              child: IgnorePointer(
                                ignoring: !nextInteractive,
                                child: Opacity(
                                  opacity: nextVisibility,
                                  child: Semantics(
                                    hint: preparing ? null : '长按打开播放队列',
                                    child: SizedBox.square(
                                      dimension: 48,
                                      child: KgGlassAction.icon(
                                        tooltip: '下一首',
                                        onPressed: hasTracks
                                            ? playerCommand(
                                                handler,
                                                handler.skipToNext,
                                              )
                                            : null,
                                        onLongPress: preparing
                                            ? null
                                            : () => showPlayerQueueSheet(
                                                context,
                                                handler,
                                              ),
                                        icon: const Icon(
                                          Icons.fast_forward_rounded,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniTrackInfo extends StatefulWidget {
  const _MiniTrackInfo({
    required this.item,
    required this.dockAnchor,
    required this.ambience,
  });
  final MediaItem item;
  final PlayerDockAnchor? dockAnchor;
  final PlayerAmbienceCache ambience;

  @override
  State<_MiniTrackInfo> createState() => _MiniTrackInfoState();
}

class _MiniTrackInfoState extends State<_MiniTrackInfo> {
  MediaItem get item => widget.item;
  PlayerAmbienceKey? _wanted;
  Object? _warmJob;
  bool? _routeCurrent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warmArtwork();
  }

  @override
  void didUpdateWidget(_MiniTrackInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.artUri != item.artUri) _warmArtwork();
  }

  void _warmArtwork() {
    // Wait for the audio handler's disk prefetch. Do not request a second
    // remote variant merely because the dock became visible.
    final uri = item.artUri;
    final source = uri?.scheme == 'file'
        ? playerArtworkSource(context, item)
        : null;
    final desired = source == null
        ? null
        : (
            source: source,
            size: MediaQuery.sizeOf(context),
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
            base: KgColors.dark.elevatedHigh,
          );
    final cache = widget.ambience;
    if (_wanted != desired) {
      _wanted = desired;
      _warmJob = null;
      cache.retain(desired);
    }
    final route = ModalRoute.of(context);
    final current = route?.isCurrent != false;
    if (_routeCurrent != current) {
      _routeCurrent = current;
      _warmJob = null;
    }
    if (desired == null ||
        uri == null ||
        _warmJob != null ||
        cache.contains(desired) ||
        !current) {
      return;
    }
    final job = Object();
    _warmJob = job;
    final scheduler = SchedulerBinding.instance;
    final router = GoRouter.maybeOf(context);
    bool canStart() =>
        mounted &&
        identical(_warmJob, job) &&
        route?.isCurrent != false &&
        router?.routeInformationProvider.value.uri.path != '/player' &&
        (scheduler.lifecycleState == null ||
            scheduler.lifecycleState == AppLifecycleState.resumed) &&
        scheduler.transientCallbackCount == 0;
    void whenIdle(VoidCallback action) {
      if (!mounted || !identical(_warmJob, job)) return;
      if (route?.isCurrent == false) {
        _warmJob = null;
        return;
      }
      if (!canStart()) {
        scheduler.addPostFrameCallback((_) => whenIdle(action));
        return;
      }
      action();
    }

    Future<void> warmStillBackdrop(ImageConfiguration configuration) async {
      if (!await PlayerAmbienceCache.isStillLocalCover(uri)) return;
      whenIdle(() => cache.warm(desired, configuration, canStart: canStart));
    }

    void afterFrame(Duration _) => whenIdle(() {
      final configuration = createLocalImageConfiguration(context);
      // Resolve the exact full-player cover. Animated covers only use this
      // decode prewarm and retain their original live background.
      unawaited(
        precacheImage(desired.source, context, onError: (_, _) {}).then((_) {
          whenIdle(() => unawaited(warmStillBackdrop(configuration)));
        }),
      );
    });

    scheduler.addPostFrameCallback(afterFrame);
  }

  @override
  void dispose() {
    if (_wanted case final key?) widget.ambience.drop(key);
    _warmJob = null;
    super.dispose();
  }

  Widget _artwork() {
    final thumbnail = SizedBox.square(
      dimension: 30,
      child: AnimatedSwitcher(
        duration: KgMotion.resolve(context, KgMotion.medium),
        child: SongArtwork(
          key: ValueKey(item.id),
          url: item.artUri?.toString(),
          cacheId: 'song:${item.id}',
          size: 30,
          radius: KgRadii.dockArtwork,
        ),
      ),
    );
    final dock = widget.dockAnchor;
    if (dock == null) return thumbnail;
    return DockArtworkAnchor(
      key: dock.artworkKey,
      songId: item.id,
      child: ValueListenableBuilder(
        valueListenable: dock.flightArtwork,
        child: thumbnail,
        builder: (context, flying, child) =>
            Opacity(opacity: flying == item.id ? 0 : 1, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _artwork(),
      const SizedBox(width: 9),
      Expanded(
        child: PlayerMetadataSwap(
          child: Column(
            key: ValueKey(item.id),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                item.artist ?? '未知歌手',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _MiniTransport extends StatelessWidget {
  const _MiniTransport({required this.handler, required this.preparing});
  final MusicAudioHandler handler;
  final bool preparing;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final transport = PlayerTransportState(
        snapshot.data ?? handler.playbackState.value,
      );
      return PlayerPlayPauseButton(
        handler: handler,
        transport: transport,
        glyphSize: 28,
        preparing: preparing,
      );
    },
  );
}
