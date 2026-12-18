import 'package:flutter/widgets.dart';

/// Keep one chrome surface through the platform IME's inset animation, but
/// remove its hit, keyboard and semantics targets as soon as editing overlays.
class DockKeyboardTransition extends StatelessWidget {
  const DockKeyboardTransition({
    super.key,
    required this.visibility,
    required this.blocksInput,
    required this.child,
    this.reserveHeight = false,
  });

  final double visibility;
  final bool blocksInput;
  final bool reserveHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = Offstage(
      offstage: visibility == 0,
      child: TickerMode(
        enabled: visibility > 0,
        child: ExcludeSemantics(
          excluding: blocksInput,
          child: ExcludeFocus(
            excluding: blocksInput,
            child: IgnorePointer(
              ignoring: blocksInput,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - visibility)),
                child: Opacity(opacity: visibility, child: child),
              ),
            ),
          ),
        ),
      ),
    );
    return reserveHeight
        ? ClipRect(
            clipBehavior: visibility == 1 ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: visibility,
              child: content,
            ),
          )
        : content;
  }
}
