import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_liquid_thumb.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';

/// Only live transport state repaints these buttons; cover, lyrics and queue
/// do not subscribe to the engine's position ticker.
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
      final foreground = KgColors.of(context).textPrimary;
      final hasQueue = handler.songs.isNotEmpty;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            tooltip: '上一首',
            color: foreground,
            onPressed: hasQueue ? handler.skipToPrevious : null,
            icon: Icon(Icons.fast_rewind_rounded, size: compact ? 31 : 38),
          ),
          IconButton(
            tooltip: transport.actionLabel,
            style: IconButton.styleFrom(
              minimumSize: Size.square(compact ? 56 : 68),
              foregroundColor: foreground,
            ),
            onPressed: transport.pauseAction ? handler.pause : handler.play,
            icon: transport.buffering
                ? KgBusyIndicator(size: compact ? 26 : 32, color: foreground)
                : AnimatedSwitcher(
                    duration: KgMotion.resolve(context, KgMotion.fast),
                    child: Icon(
                      transport.playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      key: ValueKey(transport.playing),
                      size: compact ? 42 : 54,
                    ),
                  ),
          ),
          IconButton(
            tooltip: '下一首',
            color: foreground,
            onPressed: hasQueue ? handler.skipToNext : null,
            icon: Icon(Icons.fast_forward_rounded, size: compact ? 31 : 38),
          ),
        ],
      );
    },
  );
}

class PlayerVolumeSlider extends StatelessWidget {
  const PlayerVolumeSlider({super.key, required this.handler});
  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) {
    final colors = KgColors.of(context);
    return Row(
      children: [
        Icon(Icons.volume_mute_rounded, color: colors.textMuted, size: 16),
        Expanded(
          child: Semantics(
            label: '播放器音量',
            child: StreamBuilder<double>(
              stream: handler.volumeStream.distinct(),
              initialData: handler.volume,
              builder: (context, snapshot) => SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: colors.textMuted,
                  inactiveTrackColor: colors.textMuted.withValues(alpha: 0.28),
                  thumbColor: colors.textPrimary,
                  trackHeight: 5,
                  thumbShape: KgLiquidThumb(
                    reduced: MediaQuery.disableAnimationsOf(context),
                  ),
                ),
                child: Slider(
                  key: const ValueKey('player-volume'),
                  value: (snapshot.data ?? 1).clamp(0, 1),
                  semanticFormatterCallback: (value) =>
                      '${(100 * value).round()}%',
                  onChanged: (value) => unawaited(
                    handler.setVolume(value).catchError((Object _) {
                      if (context.mounted) showAppError(context, '未能调整播放器音量');
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
        Icon(Icons.volume_up_rounded, color: colors.textMuted, size: 19),
      ],
    );
  }
}
