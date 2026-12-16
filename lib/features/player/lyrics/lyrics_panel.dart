import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/kg_status.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kgmusic/app/providers.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/models/lyric.dart';
import 'package:kgmusic/core/models/song.dart';

class LyricsPanel extends ConsumerStatefulWidget {
  const LyricsPanel({
    required this.song,
    required this.positionStream,
    required this.onSeek,
    this.initialPosition = Duration.zero,
    super.key,
  });

  final Song song;
  final Stream<Duration> positionStream;
  final Future<void> Function(Duration position) onSeek;
  final Duration initialPosition;

  @override
  ConsumerState<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends ConsumerState<LyricsPanel> {
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<Duration>? _positionSubscription;
  LyricDocument? _document;
  Object? _error;
  bool _loading = true;
  bool _following = true;
  int _generation = 0;
  int _positionMs = 0;
  int? _activeLine;
  int _playedWords = 0;
  _LyricLayout? _layout;

  @override
  void initState() {
    super.initState();
    _positionMs = widget.initialPosition.inMilliseconds;
    _listenToPosition();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant LyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.positionStream, widget.positionStream)) {
      _listenToPosition();
    }
    if (_songIdentity(oldWidget.song) != _songIdentity(widget.song)) {
      _following = true;
      _activeLine = null;
      _playedWords = 0;
      _positionMs = widget.initialPosition.inMilliseconds;
      _layout = null;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _listenToPosition() {
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = widget.positionStream.listen(_onPosition);
  }

  Future<void> _load({bool forceRefresh = false}) async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _document = null;
    });
    try {
      final document = await ref
          .read(lyricsRepositoryProvider)
          .load(widget.song, forceRefresh: forceRefresh);
      if (!mounted || generation != _generation) return;
      setState(() {
        _document = document;
        _loading = false;
      });
      _updateTimeline(_positionMs, force: true);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _onPosition(Duration position) {
    _positionMs = position.inMilliseconds;
    _updateTimeline(_positionMs);
  }

  void _updateTimeline(int positionMs, {bool force = false}) {
    final document = _document;
    if (!mounted || document == null) return;
    final line = document.lineIndexAt(positionMs);
    final words = line == null ? 0 : document.playedWordCount(line, positionMs);
    if (!force && line == _activeLine && words == _playedWords) return;
    final lineChanged = line != _activeLine;
    setState(() {
      _activeLine = line;
      _playedWords = words;
    });
    if (lineChanged && line != null && _following) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(line));
    }
  }

  void _scrollTo(int index) {
    if (!_scrollController.hasClients) return;
    final layout = _layout;
    if (layout == null || index >= layout.extents.length) return;
    final target = layout.scrollOffsetFor(index);
    final position = _scrollController.position;
    final offset = target.clamp(0.0, position.maxScrollExtent).toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(offset);
      return;
    }
    _scrollController.animateTo(
      offset,
      duration: KgMotion.resolve(context, KgMotion.slow),
      curve: KgMotion.standard,
    );
  }

  void _resumeFollowing() {
    setState(() => _following = true);
    final active = _activeLine;
    if (active != null) _scrollTo(active);
  }

  Future<void> _seekTo(int index) async {
    final document = _document;
    if (document == null) return;
    _following = true;
    await widget.onSeek(Duration(milliseconds: document.seekPositionMs(index)));
    if (mounted) {
      setState(() {});
      _scrollTo(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const KgLoadingView();
    }
    if (_error != null) {
      return _LyricsMessage(
        icon: Icons.sync_problem_rounded,
        title: '歌词加载失败',
        actionLabel: '重试',
        onAction: () => _load(forceRefresh: true),
      );
    }
    final document = _document;
    if (document == null || document.lines.isEmpty) {
      return const _LyricsMessage(icon: Icons.lyrics_outlined, title: '暂无歌词');
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final style = TextStyle(
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          fontSize: 26,
          height: 1.21,
          fontWeight: FontWeight.w700,
        );
        final secondary = style.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          height: 1.36,
        );
        final metrics = (
          document: document,
          width: (constraints.maxWidth - 48).clamp(1.0, double.infinity),
          viewport: constraints.maxHeight,
          direction: Directionality.of(context),
          scaler: MediaQuery.textScalerOf(context),
          style: style,
          secondary: secondary,
        );
        if (_layout?.key != metrics) {
          _layout = _LyricLayout(metrics);
          if (_following && _activeLine != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final line = _activeLine;
              if (mounted && _following && line != null) _scrollTo(line);
            });
          }
        }
        final layout = _layout!;
        return Stack(
          children: [
            NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                if (notification.direction != ScrollDirection.idle &&
                    _following) {
                  setState(() => _following = false);
                }
                return false;
              },
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0, 0.1, 0.9, 1],
                ).createShader(bounds),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.only(
                    top: layout.leading,
                    bottom: layout.trailing,
                  ),
                  itemExtentBuilder: (index, _) => layout.extents[index],
                  itemCount: document.lines.length,
                  itemBuilder: (context, index) => _LyricLineTile(
                    line: document.lines[index],
                    style: style,
                    secondaryStyle: secondary,
                    active: index == _activeLine,
                    playedWords: index == _activeLine ? _playedWords : 0,
                    onTap: () => _seekTo(index),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: KgStateTransition(
                alignment: Alignment.bottomRight,
                child: _following
                    ? const SizedBox.shrink()
                    : FilledButton.tonalIcon(
                        onPressed: _resumeFollowing,
                        icon: const Icon(Icons.my_location_rounded, size: 16),
                        label: const Text('回到当前歌词'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

typedef _LyricLayoutKey = ({
  LyricDocument document,
  double width,
  double viewport,
  TextDirection direction,
  TextScaler scaler,
  TextStyle style,
  TextStyle secondary,
});

/// Recompute only when lyrics, viewport, or typography changes, never on a
/// playback tick. Real line heights let long lyrics wrap without losing sync.
class _LyricLayout {
  _LyricLayout(this.key) {
    final painter = TextPainter(
      textDirection: key.direction,
      textScaler: key.scaler,
    );
    double measure(String text, TextStyle style) {
      painter.text = TextSpan(text: text, style: style);
      painter.layout(maxWidth: key.width);
      return painter.height.ceilToDouble();
    }

    try {
      for (final line in key.document.lines) {
        final secondary = line.secondaryText;
        final mainText = line.words.isEmpty
            ? line.text
            : line.words.map((word) => word.text).join();
        final translation = secondary == null
            ? 0
            : 6 + measure(secondary, key.secondary);
        final height = (32 + measure(mainText, key.style) + translation).clamp(
          48.0,
          double.infinity,
        );
        extents.add(height);
        cumulative.add(cumulative.last + height);
      }
    } finally {
      painter.dispose();
    }
  }

  final _LyricLayoutKey key;
  final extents = <double>[];
  final cumulative = <double>[0];

  double get anchor => key.viewport * 0.5;
  double get leading => (anchor - extents.first / 2).clamp(0, double.infinity);
  double get trailing =>
      (key.viewport - anchor - extents.last / 2).clamp(0, double.infinity);

  double scrollOffsetFor(int index) =>
      leading + cumulative[index] + extents[index] / 2 - anchor;
}

class _LyricLineTile extends StatelessWidget {
  const _LyricLineTile({
    required this.line,
    required this.style,
    required this.secondaryStyle,
    required this.active,
    required this.playedWords,
    required this.onTap,
  });

  final LyricLine line;
  final TextStyle style;
  final TextStyle secondaryStyle;
  final bool active;
  final int playedWords;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final secondary = line.secondaryText;
    final colors = KgColors.of(context);
    final color = active ? colors.textPrimary : colors.textMuted;
    final words = line.words;
    return Semantics(
      selected: active,
      button: true,
      label: [line.text, ?secondary].join('，'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!active || words.isEmpty)
                  AnimatedDefaultTextStyle(
                    duration: KgMotion.resolve(context, KgMotion.fast),
                    style: style.copyWith(color: color),
                    child: Text(line.text),
                  )
                else
                  Text.rich(
                    TextSpan(
                      children: [
                        for (var index = 0; index < words.length; index++)
                          TextSpan(
                            text: words[index].text,
                            style: TextStyle(
                              color: index < playedWords
                                  ? color
                                  : colors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    style: style,
                  ),
                if (secondary != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    secondary,
                    style: secondaryStyle.copyWith(color: colors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LyricsMessage extends StatelessWidget {
  const _LyricsMessage({
    required this.icon,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 34, color: KgColors.of(context).textMuted),
        const SizedBox(height: 10),
        Text(title, style: TextStyle(color: KgColors.of(context).textMuted)),
        if (actionLabel != null) ...[
          const SizedBox(height: 12),
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    ),
  );
}

String _songIdentity(Song song) =>
    '${song.id}|${song.mixSongId}|${song.hashes.standard}';
