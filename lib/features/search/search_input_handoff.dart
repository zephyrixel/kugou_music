import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

enum _Slot { title, tabs, progress, results, editor }

/// Positions a single live TextField. Insets may change every platform frame;
/// re-laying out the same element preserves its selection, connection and IME
/// composition rather than transferring them between two editable widgets.
class SearchInputHandoff extends StatelessWidget {
  const SearchInputHandoff({
    super.key,
    required this.progress,
    required this.compact,
    required this.title,
    required this.tabs,
    required this.progressBar,
    required this.results,
    required this.editor,
  });

  final double progress;
  final bool compact;
  final Widget title;
  final Widget tabs;
  final Widget progressBar;
  final Widget results;
  final Widget editor;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: CustomMultiChildLayout(
      key: const ValueKey('search-input-handoff'),
      delegate: _SearchInputLayout(
        progress,
        compact,
        Directionality.of(context),
      ),
      children: [
        LayoutId(
          id: _Slot.title,
          child: ExcludeSemantics(
            excluding: progress == 1 || compact,
            child: Opacity(opacity: compact ? 0 : 1 - progress, child: title),
          ),
        ),
        LayoutId(
          id: _Slot.results,
          child: ClipRect(child: results),
        ),
        LayoutId(id: _Slot.tabs, child: tabs),
        LayoutId(id: _Slot.progress, child: progressBar),
        LayoutId(id: _Slot.editor, child: editor),
      ],
    ),
  );
}

class _SearchInputLayout extends MultiChildLayoutDelegate {
  _SearchInputLayout(this.progress, this.compact, this.direction);

  final double progress;
  final bool compact;
  final TextDirection direction;

  @override
  void performLayout(Size size) {
    final margin = math.min(KgSpacing.lg, size.width * 0.08);
    final width = math.max(0.0, size.width - margin * 2);
    final height = size.height;
    final side = width >= 300 ? ((162 - height) / 44).clamp(0.0, 1.0) : 0.0;
    final title = layoutChild(
      _Slot.title,
      BoxConstraints.tightFor(
        width: width,
      ).enforce(BoxConstraints(maxHeight: height)),
    );
    final tabsWidth = width * (1 - 0.60 * side);
    // Same intrinsic-height constraints as the ordinary Column header. The
    // centered tab contents otherwise expand to the entire finite viewport.
    final tabs = layoutChild(
      _Slot.tabs,
      BoxConstraints.tightFor(width: tabsWidth),
    );
    final editorWidth = math.max(
      0.0,
      width - (width * 0.40 + KgSpacing.sm) * side,
    );
    final editor = layoutChild(
      _Slot.editor,
      BoxConstraints(
        minWidth: editorWidth,
        maxWidth: editorWidth,
        maxHeight: height,
      ),
    );
    final baselineTop = compact
        ? KgSpacing.sm
        : KgSpacing.xl + title.height + KgSpacing.lg;
    final lastTop = math.max(
      0.0,
      height -
          editor.height -
          math.min(KgSpacing.xs, math.max(0.0, height - editor.height)),
    );
    final editorY = lerpDouble(
      math.min(baselineTop, lastTop),
      lastTop,
      progress,
    )!;
    final maxTabsY = math.max(0.0, height - tabs.height);
    final stackedTabsY = lerpDouble(
      math.min(baselineTop + editor.height + KgSpacing.xs, maxTabsY),
      math.min(KgSpacing.sm, maxTabsY),
      progress,
    )!;
    final sideTabsY = (editorY + (editor.height - tabs.height) / 2).clamp(
      0.0,
      maxTabsY,
    );
    final tabsY = lerpDouble(stackedTabsY, sideTabsY, side)!;
    final tabX = direction == TextDirection.ltr
        ? margin + width - tabs.width
        : margin;
    final editorX = direction == TextDirection.rtl
        ? margin + width - editor.width
        : margin;
    positionChild(_Slot.title, Offset(margin, KgSpacing.xl));
    positionChild(_Slot.tabs, Offset(tabX, tabsY));
    positionChild(_Slot.editor, Offset(editorX, editorY));

    // Results never paint through the moving edit surface. On tiny landscape
    // heights retain category navigation next to the editor when space allows.
    final contentTop = (tabsY + tabs.height + KgSpacing.xs).clamp(0.0, height);
    final contentBottom = lerpDouble(
      height,
      editorY - KgSpacing.xs,
      progress * (1 - side),
    )!.clamp(contentTop, height);
    final progressHeight = math.min(2.0, contentBottom - contentTop);
    layoutChild(
      _Slot.progress,
      BoxConstraints.tightFor(width: width, height: progressHeight),
    );
    positionChild(_Slot.progress, Offset(margin, contentTop));
    layoutChild(
      _Slot.results,
      BoxConstraints.tightFor(
        width: size.width,
        height: contentBottom - contentTop - progressHeight,
      ),
    );
    positionChild(_Slot.results, Offset(0, contentTop + progressHeight));
  }

  @override
  bool shouldRelayout(_SearchInputLayout oldDelegate) =>
      progress != oldDelegate.progress ||
      compact != oldDelegate.compact ||
      direction != oldDelegate.direction;
}
