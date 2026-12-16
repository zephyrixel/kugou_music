import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/player/player_queue_sheet.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';

class PlayerPlaybackControls extends StatelessWidget {
  const PlayerPlaybackControls({
    super.key,
    required this.handler,
    required this.compact,
  });

  final MusicAudioHandler handler;
  final bool compact;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final transport = PlayerTransportState(
        snapshot.data ?? handler.playbackState.value,
      );
      final hasQueue = handler.songs.isNotEmpty;
      final playButtonSize = compact ? 60.0 : 72.0;
      final previous = IconButton(
        tooltip: '上一首',
        onPressed: hasQueue ? handler.skipToPrevious : null,
        iconSize: compact ? 27 : 30,
        icon: const Icon(Icons.skip_previous_rounded),
      );
      final playPause = IconButton.filled(
        tooltip: transport.actionLabel,
        iconSize: compact ? 31 : 36,
        padding: EdgeInsets.zero,
        style:
            IconButton.styleFrom(
              fixedSize: Size.square(playButtonSize),
              backgroundColor: KgColors.of(context).accent,
              disabledBackgroundColor: KgColors.of(context).accent,
              foregroundColor: KgColors.of(context).onAccent,
              disabledForegroundColor: KgColors.of(context).onAccent,
              elevation: 0,
            ).copyWith(
              backgroundBuilder: (context, states, child) => Ink(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: KgGradients.button,
                ),
                child: child,
              ),
            ),
        onPressed: transport.pauseAction ? handler.pause : handler.play,
        icon: transport.buffering
            ? KgBusyIndicator(
                size: compact ? 24 : 28,
                strokeWidth: 3,
                color: KgColors.of(context).onAccent,
              )
            : AnimatedSwitcher(
                duration: KgMotion.resolve(context, KgMotion.fast),
                child: Icon(
                  transport.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  key: ValueKey(transport.playing),
                ),
              ),
      );
      final next = IconButton(
        tooltip: '下一首',
        onPressed: hasQueue ? handler.skipToNext : null,
        iconSize: compact ? 27 : 30,
        icon: const Icon(Icons.skip_next_rounded),
      );
      final mode = _ModeButton(handler: handler);
      final queue = IconButton(
        tooltip: '播放队列',
        onPressed: () => showPlayerQueueSheet(context, handler),
        icon: const Icon(Icons.queue_music_rounded),
      );
      return LayoutBuilder(
        builder: (context, constraints) {
          final singleRow = constraints.maxWidth >= playButtonSize + 4 * 48;
          if (singleRow) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [mode, previous, playPause, next, queue],
            );
          }
          return Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                children: [previous, playPause, next],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [mode, queue],
              ),
            ],
          );
        },
      );
    },
  );
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.handler});

  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackQueueState?>(
    stream: handler.queueStateStream,
    initialData: handler.queueState,
    builder: (context, snapshot) => IconButton(
      tooltip: snapshot.data?.order.label ?? '播放顺序',
      onPressed: snapshot.data == null
          ? null
          : () {
              final current = snapshot.data!.order;
              final next = PlaybackOrder
                  .values[(current.index + 1) % PlaybackOrder.values.length];
              handler.setPlaybackOrder(next);
            },
      icon: Icon(
        snapshot.data?.order == PlaybackOrder.shuffle
            ? Icons.shuffle_rounded
            : snapshot.data?.order == PlaybackOrder.repeatOne
            ? Icons.repeat_one_rounded
            : Icons.repeat_rounded,
        color: snapshot.data?.order == PlaybackOrder.sequential
            ? KgColors.of(context).textMuted
            : KgColors.of(context).accent,
      ),
    ),
  );
}
