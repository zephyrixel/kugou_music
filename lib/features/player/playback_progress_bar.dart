import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/core/widgets/kg_slider_commit.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

class PlaybackProgressBar extends StatefulWidget {
  const PlaybackProgressBar({
    super.key,
    required this.durationStream,
    required this.positionStream,
    required this.onSeek,
    this.bufferedPositionStream,
    this.initialDuration,
    this.initialPosition = Duration.zero,
    this.initialBufferedPosition = Duration.zero,
    this.compactTrack = false,
    this.placeholder = false,
    this.status,
  });

  final Stream<Duration?>? durationStream;
  final Stream<Duration>? positionStream;
  final Future<void> Function(Duration position) onSeek;
  final Stream<Duration>? bufferedPositionStream;
  final Duration? initialDuration;
  final Duration initialPosition;
  final Duration initialBufferedPosition;
  final bool compactTrack;
  final bool placeholder;
  final Widget? status;

  @override
  State<PlaybackProgressBar> createState() => _PlaybackProgressBarState();
}

class _PlaybackProgressBarState extends State<PlaybackProgressBar> {
  static const _thumbRadius = 12.0;
  bool _dragging = false;
  double? _dragValue;

  void _finishDrag() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _dragValue = null;
    });
  }

  void _seek(double milliseconds) {
    _finishDrag();
    unawaited(widget.onSeek(Duration(milliseconds: milliseconds.round())));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration?>(
    stream: widget.durationStream,
    initialData: widget.initialDuration,
    builder: (context, durationSnapshot) {
      final duration =
          durationSnapshot.data ?? widget.initialDuration ?? Duration.zero;
      return StreamBuilder<Duration>(
        stream: widget.positionStream,
        initialData: widget.initialPosition,
        builder: (context, positionSnapshot) {
          final position = positionSnapshot.data ?? Duration.zero;
          final max = duration.inMilliseconds
              .toDouble()
              .clamp(1, double.infinity)
              .toDouble();
          final currentValue = position.inMilliseconds.toDouble();
          final value = (_dragging ? _dragValue ?? currentValue : currentValue)
              .clamp(0, max)
              .toDouble();
          return StreamBuilder<Duration>(
            stream: widget.bufferedPositionStream,
            initialData: widget.initialBufferedPosition,
            builder: (context, bufferedSnapshot) {
              final buffered = (bufferedSnapshot.data ?? Duration.zero)
                  .inMilliseconds
                  .toDouble()
                  .clamp(0, max)
                  .toDouble();
              final colors = KgColors.of(context);
              final trackHeight = widget.compactTrack ? 5.0 : 3.0;
              final visiblePosition = Duration(milliseconds: value.round());
              return Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: ExcludeSemantics(
                            child: IgnorePointer(
                              child: Center(
                                child: SizedBox(
                                  width: double.infinity,
                                  child: glass.GlassProgressIndicator.linear(
                                    value: buffered / max,
                                    height: trackHeight,
                                    minWidth: 0,
                                    color: colors.textMuted.withValues(
                                      alpha: 0.42,
                                    ),
                                    backgroundColor: colors.textMuted
                                        .withValues(alpha: 0.22),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: kgGuardSliderCommit(
                            onChangeEnd: max <= 1 ? null : _seek,
                            onCancel: _finishDrag,
                            builder: (commit) => glass.GlassSlider(
                              label: '播放进度',
                              thumbRadius: _thumbRadius,
                              trackHeight: trackHeight,
                              activeColor: widget.compactTrack
                                  ? colors.textPrimary
                                  : colors.accent,
                              inactiveColor: Colors.transparent,
                              thumbColor: colors.textPrimary,
                              semanticFormatterCallback: (value) =>
                                  formatDuration(
                                    Duration(milliseconds: value.round()),
                                  ),
                              value: value,
                              max: max,
                              onChanged: max <= 1
                                  ? null
                                  : (next) => setState(() {
                                      _dragging = true;
                                      _dragValue = next;
                                    }),
                              onChangeStart: max <= 1
                                  ? null
                                  : (_) => setState(() {
                                      _dragging = true;
                                      _dragValue = value;
                                    }),
                              onChangeEnd: commit,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.placeholder
                            ? '–:––'
                            : formatDuration(
                                _dragging ? visiblePosition : position,
                              ),
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: _dragging
                              ? KgColors.of(context).accent
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (widget.status case final status?)
                        Expanded(child: Center(child: status)),
                      Text(
                        widget.placeholder
                            ? '–:––'
                            : widget.compactTrack
                            ? '−${formatDuration(Duration(milliseconds: (max - value).round()))}'
                            : formatDuration(duration),
                        style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}
