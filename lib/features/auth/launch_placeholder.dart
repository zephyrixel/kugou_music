import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';
import 'package:kgmusic/core/widgets/kg_brand_mark.dart';

class LaunchPlaceholder extends StatelessWidget {
  const LaunchPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: kgSystemUiOverlayFor(Theme.of(context).brightness),
    child: Scaffold(
      body: Center(
        child: Semantics(
          label: '正在启动 KGMusic',
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KgBrandMark(size: 76),
              SizedBox(height: KgSpacing.md),
              ExcludeSemantics(
                child: Text(
                  'KGMusic',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
