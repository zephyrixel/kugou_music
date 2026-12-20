import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// Music's slim, thumb-free resting track with the library's live slider for
/// touch, keyboard and screen-reader adjustment. The player owns the value.
class PlayerScrubber extends StatefulWidget {
  const PlayerScrubber({
    super.key,
    required this.label,
    required this.value,
    this.max = 1,
    required this.trackHeight,
    required this.activeColor,
    required this.inactiveColor,
    required this.thumbColor,
    required this.semanticFormatterCallback,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final double max;
  final double trackHeight;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbColor;
  final String Function(double) semanticFormatterCallback;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;

  @override
  State<PlayerScrubber> createState() => _PlayerScrubberState();
}

class _PlayerScrubberState extends State<PlayerScrubber> {
  static const _thumbRadius = 12.0;
  final _focus = FocusNode();
  final _pointers = <int>{};

  @override
  void initState() {
    super.initState();
    _focus.addListener(_updateFocus);
    FocusManager.instance.addHighlightModeListener(_updateFocus);
  }

  void _updateFocus([FocusHighlightMode? _]) {
    if (mounted) setState(() {});
  }

  void _endPointer(PointerEvent event) {
    // The pointer retains its down-event hit path even if a track change
    // has already replaced this slider.
    if (mounted && _pointers.remove(event.pointer) && _pointers.isEmpty) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_updateFocus);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final showGlass =
        enabled &&
        (_pointers.isNotEmpty ||
            (_focus.hasFocus &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional));
    final fraction = (widget.value / widget.max).clamp(0.0, 1.0);
    final shade = enabled ? 1.0 : 0.5;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (!showGlass)
          Positioned.fill(
            child: Center(
              child: SizedBox(
                width: double.infinity,
                height: widget.trackHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.trackHeight / 2),
                  child: ColoredBox(
                    color: widget.inactiveColor.withValues(
                      alpha: widget.inactiveColor.a * shade,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: fraction,
                        heightFactor: 1,
                        child: ColoredBox(
                          color: widget.activeColor.withValues(
                            alpha: widget.activeColor.a * shade,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Listener(
          onPointerDown: enabled
              ? (event) {
                  if ((event.buttons & kPrimaryButton) != 0 &&
                      _pointers.add(event.pointer) &&
                      _pointers.length == 1) {
                    setState(() {});
                  }
                }
              : null,
          onPointerUp: _endPointer,
          onPointerCancel: _endPointer,
          child: Opacity(
            opacity: showGlass ? 1 : 0,
            // Opacity does not change hit testing or keyboard focus. Keep
            // the stock semantics even when the resting track paints alone.
            alwaysIncludeSemantics: true,
            child: glass.GlassSlider(
              focusNode: _focus,
              label: widget.label,
              value: widget.value,
              max: widget.max,
              trackHeight: widget.trackHeight,
              thumbRadius: _thumbRadius,
              activeColor: widget.activeColor,
              inactiveColor: widget.inactiveColor,
              thumbColor: widget.thumbColor,
              semanticFormatterCallback: widget.semanticFormatterCallback,
              onChanged: widget.onChanged,
              onChangeStart: widget.onChangeStart,
              onChangeEnd: widget.onChangeEnd,
            ),
          ),
        ),
      ],
    );
  }
}
