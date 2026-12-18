import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_liquid_thumb.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';

/// Only live transport state repaints these buttons; cover, lyrics and queue
/// do not subscribe to the engine's position ticker.
class PlayerPlaybackControls extends StatelessWidget {
  const PlayerPlaybackControls({
    super.key,
    required this.handler,
    required this.compact,
    this.preparing = false,
  });

  final MusicAudioHandler handler;
  final bool compact;
  final bool preparing;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final transport = PlayerTransportState(
        snapshot.data ?? handler.playbackState.value,
      );
      final foreground = KgColors.of(context).textPrimary;
      final hasQueue = !preparing && handler.songs.isNotEmpty;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            tooltip: '上一首',
            color: foreground,
            onPressed: hasQueue
                ? playerCommand(handler, handler.skipToPrevious)
                : null,
            icon: Icon(CupertinoIcons.backward_fill, size: compact ? 31 : 38),
          ),
          PlayerPlayPauseButton(
            handler: handler,
            transport: transport,
            glyphSize: compact ? 42 : 54,
            minimumSize: compact ? 56 : 68,
            color: foreground,
            preparing: preparing,
          ),
          IconButton(
            tooltip: '下一首',
            color: foreground,
            onPressed: hasQueue
                ? playerCommand(handler, handler.skipToNext)
                : null,
            icon: Icon(CupertinoIcons.forward_fill, size: compact ? 31 : 38),
          ),
        ],
      );
    },
  );
}

/// The transport glyph is an action, not the loading indicator. Both surfaces
/// keep one stable target while state feedback is presented separately.
class PlayerPlayPauseButton extends StatelessWidget {
  const PlayerPlayPauseButton({
    super.key,
    required this.handler,
    required this.transport,
    required this.glyphSize,
    this.minimumSize,
    this.color,
    this.preparing = false,
  });

  final MusicAudioHandler handler;
  final PlayerTransportState transport;
  final double glyphSize;
  final double? minimumSize;
  final Color? color;
  final bool preparing;

  @override
  Widget build(BuildContext context) {
    final pause = !preparing && transport.pauseAction;
    final supportLabel = preparing ? '正在准备歌曲' : transport.activityLabel;
    return Semantics(
      value: supportLabel,
      child: IconButton(
        tooltip: pause ? '暂停' : '播放',
        style: IconButton.styleFrom(
          minimumSize: minimumSize == null ? null : Size.square(minimumSize!),
          foregroundColor: color,
        ),
        onPressed: preparing
            ? null
            : playerCommand(handler, pause ? handler.pause : handler.play),
        icon: SizedBox.square(
          dimension: glyphSize,
          child: AnimatedSwitcher(
            duration: KgMotion.resolve(context, KgMotion.fast),
            child: Icon(
              pause ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
              key: ValueKey(pause),
              size: glyphSize,
            ),
          ),
        ),
      ),
    );
  }
}

class PlayerBufferingNotice extends StatelessWidget {
  const PlayerBufferingNotice({super.key, required this.handler});

  final MusicAudioHandler handler;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final state = snapshot.data ?? handler.playbackState.value;
      final label = PlayerTransportState(state).activityLabel;
      return AnimatedSwitcher(
        duration: KgMotion.resolve(context, KgMotion.fast),
        child: label == null
            ? const SizedBox.shrink()
            : Text(
                label,
                key: ValueKey(label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: KgColors.of(context).textMuted,
                ),
              ),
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
        Icon(CupertinoIcons.speaker_fill, color: colors.textMuted, size: 16),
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
        Icon(CupertinoIcons.speaker_3_fill, color: colors.textMuted, size: 19),
      ],
    );
  }
}
