import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_liquid_thumb.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/player/music_audio_handler.dart';
import 'package:kgmusic/features/player/player_command.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:kgmusic/features/player/player_transport_state.dart';

/// Only live transport state repaints these buttons; cover, lyrics and queue
/// do not subscribe to the engine's position ticker.
class PlayerPlaybackControls extends StatefulWidget {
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
  State<PlayerPlaybackControls> createState() => _PlayerPlaybackControlsState();
}

class _PlayerPlaybackControlsState extends State<PlayerPlaybackControls>
    with WidgetsBindingObserver {
  static const _repeatDelay = Duration(milliseconds: 300);
  Timer? _repeat;
  _HeldTransportSeek? _hold;
  ModalRoute<dynamic>? _route;

  MusicAudioHandler get handler => widget.handler;
  bool get _canInteract =>
      mounted && !widget.preparing && _route?.isCurrent != false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_route?.isCurrent == false) _stop();
  }

  @override
  void didUpdateWidget(PlayerPlaybackControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handler != handler || widget.preparing) _stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  void _start(Duration step) {
    final source = handler.heldSeekSource;
    if (!_canInteract || _hold != null || source == null) return;
    final hold = _HeldTransportSeek(source, step);
    _hold = hold;
    unawaited(_pulse(hold));
  }

  Future<void> _pulse(_HeldTransportSeek hold) async {
    bool requested() => _canInteract && identical(_hold, hold);
    if (!requested()) {
      if (identical(_hold, hold)) _stop();
      return;
    }
    final keep = await handler.seekHeld(
      hold.source,
      hold.step,
      stillRequested: requested,
    );
    if (!identical(_hold, hold)) return;
    if (keep && requested()) {
      _repeat = Timer(_repeatDelay, () => unawaited(_pulse(hold)));
    } else {
      _stop();
    }
  }

  void _stop([Duration? step]) {
    if (step != null && _hold?.step != step) return;
    _repeat?.cancel();
    _repeat = null;
    _hold = null;
  }

  void _stepOnce(Duration step) {
    final source = handler.heldSeekSource;
    if (!_canInteract || source == null) return;
    unawaited(
      handler.seekHeld(source, step, stillRequested: () => _canInteract),
    );
  }

  Widget _skipButton({
    required bool backward,
    required Color color,
    required bool enabled,
  }) {
    final step = Duration(seconds: backward ? -5 : 5);
    final label = backward ? '上一首' : '下一首';
    final seekLabel = backward ? '快退 5 秒' : '快进 5 秒';
    final seekable = enabled && handler.heldSeekSource != null;
    return Semantics(
      label: label,
      hint: seekable ? '长按${backward ? '快退' : '快进'}' : null,
      customSemanticsActions: seekable
          ? {CustomSemanticsAction(label: seekLabel): () => _stepOnce(step)}
          : null,
      child: Tooltip(
        message: label,
        // The tooltip must not participate in the touch long-press arena.
        triggerMode: TooltipTriggerMode.manual,
        excludeFromSemantics: true,
        child: CallbackShortcuts(
          bindings: {
            SingleActivator(
              backward
                  ? LogicalKeyboardKey.arrowLeft
                  : LogicalKeyboardKey.arrowRight,
              alt: true,
            ): () =>
                _stepOnce(step),
          },
          child: Focus(
            canRequestFocus: false,
            onFocusChange: (focused) {
              if (!focused) _stop(step);
            },
            child: Listener(
              onPointerCancel: (_) => _stop(step),
              child: GestureDetector(
                excludeFromSemantics: true,
                onLongPressStart: enabled ? (_) => _start(step) : null,
                onLongPressEnd: (_) => _stop(step),
                onLongPressCancel: () => _stop(step),
                child: IconButton(
                  color: color,
                  onPressed: enabled
                      ? playerCommand(
                          handler,
                          backward
                              ? handler.skipToPrevious
                              : handler.skipToNext,
                        )
                      : null,
                  icon: Icon(
                    backward
                        ? CupertinoIcons.backward_fill
                        : CupertinoIcons.forward_fill,
                    size: widget.compact ? 31 : 38,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
    stream: handler.playbackState,
    initialData: handler.playbackState.value,
    builder: (context, snapshot) {
      final transport = PlayerTransportState(
        snapshot.data ?? handler.playbackState.value,
      );
      final foreground = KgColors.of(context).textPrimary;
      final hasQueue = !widget.preparing && handler.songs.isNotEmpty;
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _skipButton(backward: true, color: foreground, enabled: hasQueue),
          PlayerPlayPauseButton(
            handler: handler,
            transport: transport,
            glyphSize: widget.compact ? 42 : 54,
            minimumSize: widget.compact ? 56 : 68,
            color: foreground,
            preparing: widget.preparing,
          ),
          _skipButton(backward: false, color: foreground, enabled: hasQueue),
        ],
      );
    },
  );
}

class _HeldTransportSeek {
  const _HeldTransportSeek(this.source, this.step);
  final Object source;
  final Duration step;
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
