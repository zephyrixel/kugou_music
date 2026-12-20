import 'package:flutter/widgets.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/features/player/player_pane.dart';

/// Three views of the same song, not three players. Keep each visible pane in
/// its own constraints while replacing it, and expose only the current pane.
class PlayerPaneViewport extends StatefulWidget {
  const PlayerPaneViewport({
    super.key,
    required this.pane,
    required this.builder,
    this.overlay,
  });

  final PlayerPane pane;
  final Widget Function(BuildContext, PlayerPane) builder;
  final Widget Function(
    BuildContext context,
    double artworkVisibility,
    double queueVisibility,
  )?
  overlay;

  @override
  State<PlayerPaneViewport> createState() => _PlayerPaneViewportState();
}

class _PlayerPaneViewportState extends State<PlayerPaneViewport>
    with SingleTickerProviderStateMixin {
  late final _transition = AnimationController(
    vsync: this,
    duration: KgMotion.fast,
    value: 1,
  );
  Map<PlayerPane, double> _from = const {};

  double _visibility(PlayerPane pane, PlayerPane target) {
    final start = _from[pane] ?? 0;
    final t = KgMotion.standard.transform(_transition.value);
    return start + ((pane == target ? 1.0 : 0.0) - start) * t;
  }

  @override
  void didUpdateWidget(PlayerPaneViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pane == widget.pane) return;
    _from = {
      for (final pane in PlayerPane.values)
        pane: _visibility(pane, oldWidget.pane),
    };
    _transition.forward(from: 0);
  }

  @override
  void dispose() {
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final views = {
      for (final pane in PlayerPane.values) pane: widget.builder(context, pane),
    };
    double visibility(PlayerPane pane) => reduceMotion
        ? (pane == widget.pane ? 1 : 0)
        : _visibility(pane, widget.pane);
    return AnimatedBuilder(
      animation: _transition,
      builder: (context, _) => Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          for (final pane in PlayerPane.values)
            if (pane == widget.pane || visibility(pane) > 0)
              _layer(pane, visibility(pane), views[pane]!),
          if (widget.overlay case final overlay?)
            overlay(
              context,
              visibility(PlayerPane.artwork),
              visibility(PlayerPane.queue),
            ),
        ],
      ),
    );
  }

  Widget _layer(PlayerPane pane, double visibility, Widget view) {
    final active = pane == widget.pane;
    return ExcludeFocus(
      key: ValueKey(pane),
      excluding: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: IgnorePointer(
          ignoring: !active,
          child: TickerMode(
            enabled: active,
            // Only the artwork is safe to fade. The other panes can contain
            // native glass: clipping doesn't swap their backdrop paint path.
            child: pane == PlayerPane.artwork
                ? Opacity(opacity: visibility, child: view)
                : ClipRect(clipper: _PaneReveal(visibility), child: view),
          ),
        ),
      ),
    );
  }
}

class _PaneReveal extends CustomClipper<Rect> {
  const _PaneReveal(this.visibility);
  final double visibility;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * visibility);

  @override
  bool shouldReclip(_PaneReveal oldClipper) =>
      oldClipper.visibility != visibility;
}
