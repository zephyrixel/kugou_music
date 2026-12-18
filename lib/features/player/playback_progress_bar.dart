import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_liquid_thumb.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/song.dart';
import 'package:kgmusic/features/player/seek_lens_track.dart';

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
  bool _dragging = false;
  double? _dragValue;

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
              final useLens = widget.compactTrack && max > 1;
              final reducedMotion = MediaQuery.disableAnimationsOf(context);
              final visiblePosition = Duration(milliseconds: value.round());
              return Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _dragging ? 1.0 : 0.0),
                      duration: KgMotion.resolve(context, KgMotion.press),
                      builder: (context, emphasis, child) => SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: widget.compactTrack
                              ? 5 +
                                    (useLens && reducedMotion
                                        ? 0
                                        : emphasis * 3)
                              : 3 + emphasis,
                          trackShape: useLens
                              ? SeekLensTrack(
                                  lift: reducedMotion ? 0 : emphasis,
                                )
                              : null,
                          overlayColor: useLens
                              ? WidgetStateColor.resolveWith(
                                  (states) =>
                                      states.contains(WidgetState.focused)
                                      ? KgColors.of(context).focus
                                      : Colors.transparent,
                                )
                              : null,
                          activeTrackColor: widget.compactTrack
                              ? KgColors.of(context).textPrimary
                              : null,
                          thumbColor: widget.compactTrack
                              ? KgColors.of(context).textPrimary
                              : null,
                          thumbShape: useLens
                              ? SliderComponentShape.noThumb
                              : widget.compactTrack
                              ? KgLiquidThumb(
                                  reduced: MediaQuery.disableAnimationsOf(
                                    context,
                                  ),
                                )
                              : RoundSliderThumbShape(
                                  enabledThumbRadius: 5 + emphasis * 3,
                                ),
                        ),
                        child: child!,
                      ),
                      child: Slider(
                        padding: widget.compactTrack ? EdgeInsets.zero : null,
                        semanticFormatterCallback: (value) => formatDuration(
                          Duration(milliseconds: value.round()),
                        ),
                        value: value,
                        max: max,
                        secondaryTrackValue: buffered,
                        onChangeStart: max <= 1
                            ? null
                            : (_) => setState(() {
                                _dragging = true;
                                _dragValue = value;
                              }),
                        onChanged: max <= 1
                            ? null
                            : (next) => setState(() {
                                _dragging = true;
                                _dragValue = next;
                              }),
                        onChangeEnd: max <= 1
                            ? null
                            : (next) {
                                setState(() {
                                  _dragging = false;
                                  _dragValue = null;
                                });
                                unawaited(
                                  widget.onSeek(
                                    Duration(milliseconds: next.round()),
                                  ),
                                );
                              },
                      ),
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
