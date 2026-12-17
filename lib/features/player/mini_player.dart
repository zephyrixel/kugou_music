import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kgmusic/app/player_navigation.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_glass.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/core/widgets/song_artwork.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';
import 'package:kgmusic/features/player/track_swipe.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key, this.density = 0});

  final double density;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.watch(audioHandlerProvider);
    return StreamBuilder<MediaItem?>(
      stream: handler.mediaItem,
      initialData: handler.mediaItem.value,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null) return const SizedBox.shrink();
        final hasTracks = handler.songs.isNotEmpty;
        final nextVisibility =
            1 - const Interval(0.20, 0.72).transform(density.clamp(0.0, 1.0));
        final nextInteractive = nextVisibility >= 0.86;
        return KgGlass(
          role: KgGlassRole.dock,
          interactive: true,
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
                    child: _MiniTrackInfo(item: item),
                  ),
                ),
              ),
              Positioned.fill(
                child: TrackSwipe(
                  onPrevious: handler.skipToPrevious,
                  onNext: handler.skipToNext,
                  child: Semantics(
                    button: true,
                    label: '打开播放器，${item.title}，${item.artist ?? '未知歌手'}',
                    child: InkWell(
                      key: const ValueKey('mini-player-open'),
                      customBorder: const StadiumBorder(),
                      onTap: () => openPlayer(
                        GoRouter.of(context),
                        dockContext: context,
                      ),
                    ),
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
                      child: _MiniTransport(handler: handler),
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
                                    hint: '长按打开播放队列',
                                    child: SizedBox.square(
                                      dimension: 48,
                                      child: IconButton(
                                        tooltip: '下一首',
                                        onPressed: hasTracks
                                            ? handler.skipToNext
                                            : null,
                                        onLongPress: () => showPlayerQueueSheet(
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

class _MiniTrackInfo extends StatelessWidget {
  const _MiniTrackInfo({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Hero(
        tag: 'player-artwork:${item.id}',
        transitionOnUserGestures: true,
        createRectTween: (begin, end) =>
            MaterialRectCenterArcTween(begin: begin, end: end),
        child: AnimatedSwitcher(
          layoutBuilder: (child, previous) => Stack(
            fit: StackFit.passthrough,
            alignment: Alignment.center,
            children: [...previous, ?child],
          ),
          duration: KgMotion.resolve(context, KgMotion.medium),
          child: SongArtwork(
            key: ValueKey(item.id),
            url: item.artUri?.toString(),
            cacheId: 'song:${item.id}',
            size: 30,
            radius: KgRadii.dockArtwork,
          ),
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: AnimatedSwitcher(
          duration: KgMotion.resolve(context, KgMotion.medium),
          layoutBuilder: (child, previous) => Stack(
            alignment: Alignment.centerLeft,
            children: [...previous, ?child],
          ),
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
  const _MiniTransport({required this.handler});
  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final transport = PlayerTransportState(
        snapshot.data ?? handler.playbackState.value,
      );
      return IconButton(
        tooltip: transport.actionLabel,
        onPressed: transport.pauseAction ? handler.pause : handler.play,
        icon: transport.buffering
            ? const KgBusyIndicator(size: 18)
            : AnimatedSwitcher(
                duration: KgMotion.resolve(context, KgMotion.fast),
                child: Icon(
                  transport.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  key: ValueKey(transport.playing),
                  size: 28,
                ),
              ),
      );
    },
  );
}
