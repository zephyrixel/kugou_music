import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';

class PlayerQualitySelector extends StatelessWidget {
  const PlayerQualitySelector({
    super.key,
    required this.handler,
    required this.song,
    this.iconOnly = false,
  });

  final MusicAudioHandler handler;
  final Song song;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackQualityState>(
    stream: handler.qualityStateStream,
    initialData: handler.qualityState,
    builder: (context, snapshot) {
      final state = snapshot.data ?? handler.qualityState;
      return PopupMenuButton<AudioQuality>(
        useRootNavigator: true,
        popUpAnimationStyle: KgMotion.menuStyle(context),
        tooltip: '切换播放音质',
        enabled: !state.switching,
        onSelected: (quality) => _switchQuality(context, quality),
        itemBuilder: (context) => AudioQuality.values
            .map(
              (quality) => PopupMenuItem<AudioQuality>(
                value: quality,
                enabled: quality.isAvailableFor(song),
                child: Row(
                  children: [
                    Icon(
                      state.requested == quality
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: !quality.isAvailableFor(song)
                          ? KgColors.of(context).disabled
                          : state.requested == quality
                          ? KgColors.of(context).accent
                          : KgColors.of(context).textMuted,
                    ),
                    const SizedBox(width: 8),
                    Flexible(child: Text(quality.label)),
                  ],
                ),
              ),
            )
            .toList(growable: false),
        icon: iconOnly
            ? Icon(
                state.switching ? Icons.sync_rounded : Icons.graphic_eq_rounded,
              )
            : null,
        child: iconOnly
            ? null
            : Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: KgColors.of(context).borderSubtle,
                  borderRadius: BorderRadius.circular(KgRadii.pill),
                  border: Border.all(color: KgColors.of(context).borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      state.switching
                          ? Icons.sync_rounded
                          : Icons.graphic_eq_rounded,
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _qualityLabel(state),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down_rounded, size: 18),
                  ],
                ),
              ),
      );
    },
  );

  String _qualityLabel(PlaybackQualityState state) {
    if (state.switching) return '切换中';
    final actual = state.actual ?? state.requested;
    return state.fellBack ? '${actual.label} · 自动调整' : actual.label;
  }

  Future<void> _switchQuality(
    BuildContext context,
    AudioQuality quality,
  ) async {
    try {
      await handler.setPlaybackQuality(quality);
    } catch (_) {
      if (context.mounted) showAppError(context, '音质切换失败，请稍后重试');
    }
  }
}
