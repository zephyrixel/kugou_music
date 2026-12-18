import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_glass_menu.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/models/playback.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/core/player/playback_queue.dart';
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
      if (handler.queueState?.origin.kind ==
          PlaybackQueueOriginKind.downloads) {
        final label = '本地文件 · ${(state.actual ?? state.requested).label}';
        return Tooltip(
          message: label,
          child: Semantics(
            label: label,
            child: ExcludeSemantics(
              child: SizedBox(
                width: iconOnly ? 48 : null,
                height: 48,
                child: Center(
                  child: iconOnly
                      ? const Icon(Icons.download_done_rounded)
                      : Text(label),
                ),
              ),
            ),
          ),
        );
      }
      return KgGlassMenuButton<AudioQuality>(
        tooltip: '切换播放音质',
        enabled: !state.switching,
        onSelected: (quality) => _switchQuality(context, quality),
        initialValue: state.requested,
        itemBuilder: (_) => [
          for (final quality in AudioQuality.values)
            KgGlassMenuItem(
              value: quality,
              label: quality.label,
              detail: quality.detail,
              enabled: quality.isAvailableFor(song),
            ),
        ],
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
