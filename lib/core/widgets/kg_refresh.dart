import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Retains the platform-independent overscroll/refresh state machine without
/// its Material progress disk or changing the descendant's scroll physics.
class KgRefresh extends StatefulWidget {
  const KgRefresh({super.key, required this.onRefresh, required this.child});

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<KgRefresh> createState() => _KgRefreshState();
}

class _KgRefreshState extends State<KgRefresh> {
  RefreshIndicatorStatus? _status;
  bool _pastLeadingEdge = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || _status != RefreshIndicatorStatus.drag) {
      return false;
    }
    final pastEdge = switch (notification) {
      OverscrollNotification(:final overscroll) => overscroll < 0,
      ScrollUpdateNotification(:final metrics) =>
        metrics.pixels < metrics.minScrollExtent,
      _ => _pastLeadingEdge,
    };
    if (pastEdge != _pastLeadingEdge) {
      setState(() => _pastLeadingEdge = pastEdge);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final active = _status == RefreshIndicatorStatus.refresh;
    final visible =
        active ||
        _status == RefreshIndicatorStatus.armed ||
        _status == RefreshIndicatorStatus.snap ||
        (_status == RefreshIndicatorStatus.drag && _pastLeadingEdge);
    final color = KgColors.of(context).textMuted;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator.noSpinner(
            onRefresh: () {
              // The toolkit moves snap -> refresh when it invokes onRefresh.
              setState(() => _status = RefreshIndicatorStatus.refresh);
              return widget.onRefresh();
            },
            onStatusChange: (status) => setState(() {
              _status = status;
              if (status != RefreshIndicatorStatus.drag) {
                _pastLeadingEdge = false;
              }
            }),
            child: widget.child,
          ),
        ),
        if (visible)
          PositionedDirectional(
            top: KgSpacing.sm,
            start: 0,
            end: 0,
            child: IgnorePointer(
              child: Center(
                child: Semantics(
                  container: active,
                  liveRegion: active,
                  label: active ? '正在刷新' : null,
                  child: ExcludeSemantics(
                    child: active
                        ? CupertinoActivityIndicator(
                            color: color,
                            animating: !MediaQuery.disableAnimationsOf(context),
                          )
                        : CupertinoActivityIndicator.partiallyRevealed(
                            color: color,
                            progress: _status == RefreshIndicatorStatus.drag
                                ? 0.5
                                : 1,
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
