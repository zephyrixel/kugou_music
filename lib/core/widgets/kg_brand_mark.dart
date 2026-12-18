import 'package:flutter/widgets.dart';

/// Decorative mark shared with native launcher assets. The adjacent title
/// supplies the accessible name; the image does not announce it a second time.
class KgBrandMark extends StatelessWidget {
  const KgBrandMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/app_icon.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
