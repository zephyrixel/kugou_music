import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kgmusic/core/widgets/kg_motion.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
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
  bool _followScheduled = false;
  int _interaction = 0;
  int _generation = 0;
  int _positionMs = 0;
  final _timeline = ValueNotifier<_LyricHighlight>((line: null, words: 0));
  _LyricLayout? _layout;
  double _viewport = 0;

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
      _interaction++;
      _following = true;
      _timeline.value = (line: null, words: 0);
      _positionMs = widget.initialPosition.inMilliseconds;
      _layout = null;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _timeline.dispose();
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
      _updateTimeline(_positionMs);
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

  void _updateTimeline(int positionMs) {
    final document = _document;
    if (!mounted || document == null) return;
    final line = document.lineIndexAt(positionMs);
    final words = line == null ? 0 : document.playedWordCount(line, positionMs);
    final previous = _timeline.value;
    _timeline.value = (line: line, words: words);
    if (line != previous.line) _scheduleFollow();
  }

  void _scheduleFollow() {
    if (_followScheduled || !_following) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      if (!mounted) return;
      final line = _timeline.value.line;
      if (line != null) _scrollTo(line);
    });
  }

  void _scrollTo(int index) {
    if (!mounted || !_following || !_scrollController.hasClients) return;
    final layout = _layout;
    if (layout == null || index >= layout.extents.length) return;
    final position = _scrollController.position;
    final offset = layout
        .scrollOffsetFor(index, _viewport)
        .clamp(0.0, position.maxScrollExtent)
        .toDouble();
    final distance = (offset - position.pixels).abs();
    if (distance < 0.5) return;
    final viewports =
        distance / position.viewportDimension.clamp(1, double.infinity);
    if (MediaQuery.disableAnimationsOf(context) || viewports > 2) {
      // A seek across many lines is a relocation, not a fast scroll past
      // unrelated lyrics. Nearby lines still glide to the listening anchor.
      _scrollController.jumpTo(offset);
      return;
    }
    unawaited(
      _scrollController.animateTo(
        offset,
        duration: Duration(
          milliseconds: (150 + 110 * viewports.clamp(0, 1)).round(),
        ),
        curve: KgMotion.standard,
      ),
    );
  }

  void _resumeFollowing() {
    _interaction++;
    setState(() => _following = true);
    final active = _timeline.value.line;
    if (active != null) _scrollTo(active);
  }

  Future<void> _seekTo(int index) async {
    final document = _document;
    if (document == null) return;
    final interaction = ++_interaction;
    setState(() => _following = true);
    await widget.onSeek(Duration(milliseconds: document.seekPositionMs(index)));
    if (mounted &&
        interaction == _interaction &&
        identical(_document, document)) {
      _scrollTo(index);
    }
  }

  bool _onScroll(ScrollNotification notification) {
    final manual = switch (notification) {
      ScrollStartNotification(:final dragDetails) => dragDetails != null,
      UserScrollNotification(:final direction) =>
        direction != ScrollDirection.idle,
      _ => false,
    };
    if (notification.depth == 0 && manual && _following) {
      _interaction++;
      setState(() => _following = false);
    }
    return false;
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
          direction: Directionality.of(context),
          scaler: MediaQuery.textScalerOf(context),
          style: style,
          secondary: secondary,
        );
        final reflow = _layout?.key != metrics;
        if (reflow) _layout = _LyricLayout(metrics);
        if (reflow || _viewport != constraints.maxHeight) {
          _viewport = constraints.maxHeight;
          _scheduleFollow();
        }
        final layout = _layout!;
        final padding = layout.padding(_viewport);
        return Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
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
                child: ValueListenableBuilder(
                  valueListenable: _timeline,
                  builder: (context, value, child) =>
                      _LyricHighlights(value: value, child: child!),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: padding,
                    itemExtentBuilder: (index, _) => layout.extents[index],
                    itemCount: document.lines.length,
                    itemBuilder: (context, index) => _LyricLineTile(
                      index: index,
                      line: document.lines[index],
                      style: style,
                      secondaryStyle: secondary,
                      onTap: () => _seekTo(index),
                    ),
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
                    : KgGlassAction.icon(
                        kind: KgGlassActionKind.secondary,
                        onPressed: _resumeFollowing,
                        icon: const Icon(Icons.my_location_rounded, size: 16),
                        label: const Text('回到当前歌词'),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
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
  TextDirection direction,
  TextScaler scaler,
  TextStyle style,
  TextStyle secondary,
});

/// Line extents depend on text, available width and typography, not height.
/// The viewport only positions the listening anchor and end padding.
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

  double _leading(double anchor) =>
      (anchor - extents.first / 2).clamp(0, double.infinity);

  EdgeInsets padding(double viewport) {
    final anchor = viewport * 0.5;
    return EdgeInsets.only(
      top: _leading(anchor),
      bottom: (viewport - anchor - extents.last / 2).clamp(0, double.infinity),
    );
  }

  double scrollOffsetFor(int index, double viewport) {
    final anchor = viewport * 0.5;
    return _leading(anchor) + cumulative[index] + extents[index] / 2 - anchor;
  }
}

typedef _LyricHighlight = ({int? line, int words});

/// A word tick invalidates the active row; a line transition also updates the
/// old row. The scroll position still follows the same timeline.
class _LyricHighlights extends InheritedModel<int> {
  const _LyricHighlights({required this.value, required super.child});
  final _LyricHighlight value;

  @override
  bool updateShouldNotify(_LyricHighlights oldWidget) =>
      value != oldWidget.value;

  @override
  bool updateShouldNotifyDependent(
    _LyricHighlights oldWidget,
    Set<int> dependencies,
  ) =>
      dependencies.contains(value.line) ||
      (value.line != oldWidget.value.line &&
          dependencies.contains(oldWidget.value.line));
}

class _LyricLineTile extends StatelessWidget {
  const _LyricLineTile({
    required this.index,
    required this.line,
    required this.style,
    required this.secondaryStyle,
    required this.onTap,
  });

  final int index;
  final LyricLine line;
  final TextStyle style;
  final TextStyle secondaryStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highlight = InheritedModel.inheritFrom<_LyricHighlights>(
      context,
      aspect: index,
    )!.value;
    final active = highlight.line == index;
    final secondary = line.secondaryText;
    final colors = KgColors.of(context);
    final color = active ? colors.textPrimary : colors.textMuted;
    final words = line.words;
    return Semantics(
      selected: active,
      button: true,
      label: [line.text, ?secondary].join('，'),
      child: KgGlassAction(
        onPressed: onTap,
        padding: EdgeInsets.zero,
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
                              color: index < highlight.words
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
          KgGlassAction(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    ),
  );
}

String _songIdentity(Song song) =>
    '${song.id}|${song.mixSongId}|${song.hashes.standard}';
