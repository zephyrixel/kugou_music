import 'package:flutter/material.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

/// Reveal only a newly decoded image; the card geometry and placeholder
/// already exist. Memory-cache hits must not replay an entrance while scrolling.
class ArtworkFirstFrame extends StatelessWidget {
  const ArtworkFirstFrame({
    super.key,
    required this.source,
    required this.placeholder,
    required this.filterQuality,
  });

  final ImageProvider<Object> source;
  final Widget placeholder;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) => Image(
    key: ValueKey(source),
    image: source,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    filterQuality: filterQuality,
    errorBuilder: (_, _, _) => placeholder,
    frameBuilder: (context, image, frame, synchronous) {
      if (synchronous || MediaQuery.disableAnimationsOf(context)) {
        return frame == null ? placeholder : image;
      }
      return Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          placeholder,
          AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: KgMotion.medium,
            curve: Curves.easeInOut,
            child: image,
          ),
        ],
      );
    },
  );
}
