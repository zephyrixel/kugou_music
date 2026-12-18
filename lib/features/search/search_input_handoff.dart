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
    required this.showTabs,
    required this.tabs,
    required this.compactTabs,
    required this.progressBar,
    required this.results,
    required this.editor,
  });

  final double progress;
  final bool compact;
  final Widget title;
  final bool showTabs;
  final Widget tabs;
  final Widget compactTabs;
  final Widget progressBar;
  final Widget results;
  final Widget editor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final width = _SearchInputLayout.contentWidth(constraints.maxWidth);
      final labelEm = scaler.scale(14);
      final tabsHeight = math.max(48.0, labelEm * 1.4 + 24);
      final editorHeight = math.max(48.0, scaler.scale(16) * 1.5 + 20);
      final stackedHeight = tabsHeight + editorHeight + KgSpacing.lg;
      // Both existing segments have two Han characters and 16dp padding on
      // each side. When they cannot fit stacked or side by side, reserve a
      // separate 48dp mode switch alongside the same editing element.
      final fitsFullSide =
          width >= _SearchInputLayout.minFullRowWidth &&
          width * _SearchInputLayout.sideFraction >= 2 * (2 * labelEm + 32) &&
          constraints.maxHeight >= tabsHeight;
      final useCompactTabs =
          showTabs && !fitsFullSide && constraints.maxHeight < stackedHeight;

      return ClipRect(
        child: CustomMultiChildLayout(
          key: const ValueKey('search-input-handoff'),
          delegate: _SearchInputLayout(
            progress,
            compact,
            Directionality.of(context),
            useCompactTabs: useCompactTabs,
            showTabs: showTabs,
          ),
          children: [
            LayoutId(
              id: _Slot.title,
              child: ExcludeSemantics(
                excluding: progress == 1 || compact || useCompactTabs,
                child: IgnorePointer(
                  ignoring: progress > 0 || compact || useCompactTabs,
                  child: Opacity(
                    opacity: compact || useCompactTabs ? 0 : 1 - progress,
                    child: title,
                  ),
                ),
              ),
            ),
            LayoutId(
              id: _Slot.results,
              child: ClipRect(child: results),
            ),
            LayoutId(
              id: _Slot.tabs,
              child: showTabs
                  ? (useCompactTabs ? compactTabs : tabs)
                  : const SizedBox.shrink(),
            ),
            LayoutId(id: _Slot.progress, child: progressBar),
            LayoutId(id: _Slot.editor, child: editor),
          ],
        ),
      );
    },
  );
}

class _SearchInputLayout extends MultiChildLayoutDelegate {
  _SearchInputLayout(
    this.progress,
    this.compact,
    this.direction, {
    required this.useCompactTabs,
    required this.showTabs,
  });

  static const minFullRowWidth = 300.0;
  static const sideFraction = 0.40;
  static double _margin(double width) => math.min(KgSpacing.lg, width * 0.08);
  static double contentWidth(double width) =>
      math.max(0.0, width - _margin(width) * 2);

  final double progress;
  final bool compact;
  final TextDirection direction;
  final bool useCompactTabs;
  final bool showTabs;

  @override
  void performLayout(Size size) {
    final margin = _margin(size.width);
    final width = contentWidth(size.width);
    final height = size.height;
    final side = !showTabs
        ? 0.0
        : useCompactTabs
        ? 1.0
        : width >= minFullRowWidth
        ? ((162 - height) / 44).clamp(0.0, 1.0)
        : 0.0;
    final title = layoutChild(
      _Slot.title,
      BoxConstraints.tightFor(
        width: width,
      ).enforce(BoxConstraints(maxHeight: height)),
    );
    final tabsWidth = useCompactTabs
        ? math.min(48.0, width)
        : width * (1 - (1 - sideFraction) * side);
    // Same intrinsic-height constraints as the ordinary Column header. The
    // centered tab contents otherwise expand to the entire finite viewport.
    final tabs = layoutChild(
      _Slot.tabs,
      BoxConstraints.tightFor(
        width: tabsWidth,
        height: useCompactTabs ? math.min(48, height) : null,
      ),
    );
    final editorWidth = math.max(
      0.0,
      width -
          ((useCompactTabs ? tabsWidth : width * sideFraction) + KgSpacing.sm) *
              side,
    );
    final editor = layoutChild(
      _Slot.editor,
      BoxConstraints(
        minWidth: editorWidth,
        maxWidth: editorWidth,
        maxHeight: height,
      ),
    );
    final baselineTop = compact || useCompactTabs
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
    final contentTop =
        (showTabs
                ? tabsY + tabs.height + KgSpacing.xs
                : editorY + editor.height + KgSpacing.xs)
            .clamp(0.0, height);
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
      direction != oldDelegate.direction ||
      useCompactTabs != oldDelegate.useCompactTabs ||
      showTabs != oldDelegate.showTabs;
}
