import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:kgmusic/core/widgets/kg_glass_row.dart';
import 'package:kgmusic/core/widgets/playback_insets.dart';
import 'package:kgmusic/core/widgets/kg_glass_action.dart';
import 'package:kgmusic/core/design_system/kg_theme.dart';
import 'package:kgmusic/core/design_system/kg_tokens.dart';

export 'package:kgmusic/core/widgets/app_notice.dart';

class KgBusyIndicator extends StatelessWidget {
  const KgBusyIndicator({super.key, this.size = 18, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '正在加载',
    child: ExcludeSemantics(
      child: CupertinoActivityIndicator(
        radius: size / 2,
        color: color ?? KgColors.of(context).textMuted,
        animating: !MediaQuery.disableAnimationsOf(context),
      ),
    ),
  );
}

/// Report the transfer progress once to assistive technology. An unknown
/// transfer is still and has no invented percentage under Reduce Motion.
class KgLinearProgress extends StatelessWidget {
  const KgLinearProgress({
    super.key,
    this.value,
    this.minHeight = 4,
    this.backgroundColor,
    this.label = '正在加载',
  });

  final double? value;
  final double minHeight;
  final Color? backgroundColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final progress = value?.clamp(0.0, 1.0).toDouble();
    final colors = KgColors.of(context);
    return Semantics(
      container: true,
      label: label,
      value: progress == null ? null : '${(progress * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox(
          width: double.infinity,
          child: glass.GlassProgressIndicator.linear(
            height: minHeight,
            minWidth: 0,
            value:
                progress ??
                (MediaQuery.disableAnimationsOf(context) ? 0 : null),
            color: colors.accent,
            backgroundColor: backgroundColor ?? colors.divider,
          ),
        ),
      ),
    );
  }
}

class KgLoadingView extends StatelessWidget {
  const KgLoadingView({super.key, this.label, this.compact = false});

  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.all(compact ? KgSpacing.md : KgSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KgBusyIndicator(size: compact ? 22 : 30),
          if (label != null) ...[
            const SizedBox(height: KgSpacing.sm),
            Text(
              label!,
              style: TextStyle(color: KgColors.of(context).textMuted),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Static placeholders preserve geometry without adding background tickers.
class KgSkeleton extends StatelessWidget {
  const KgSkeleton({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.radius = KgRadii.medium,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: KgColors.of(context).elevatedHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class KgSongListSkeleton extends StatelessWidget {
  const KgSongListSkeleton({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '正在加载歌曲',
    child: Column(
      children: List.generate(
        rows,
        (index) => const ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: KgSpacing.xs),
            child: KgGlassRow(
              minimumHeight: 72,
              contentPadding: EdgeInsets.symmetric(
                horizontal: KgSpacing.sm,
                vertical: 6,
              ),

              leading: KgSkeleton(height: 48, width: 48),
              title: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.7,
                child: KgSkeleton(height: 14, radius: 4),
              ),
              subtitle: Padding(
                padding: EdgeInsets.only(top: 8),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.4,
                  child: KgSkeleton(height: 10, radius: 4),
                ),
              ),
              trailing: SizedBox(width: 24),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shared full-area error + retry (home / library / search / playlists).
class KgErrorView extends StatelessWidget {
  const KgErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.compact = false,
  });

  final String message;
  final Future<void> Function() onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact) ...[
          const _StatusIcon(Icons.cloud_off_rounded),
          const SizedBox(height: 12),
        ],
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        KgGlassAction.icon(
          kind: KgGlassActionKind.secondary,
          onPressed: onRetry,
          icon: const Icon(CupertinoIcons.arrow_clockwise),
          label: const Text('重试'),
        ),
      ],
    );
    if (compact) return body;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + PlaybackInsets.bottomOf(context),
        ),
        child: body,
      ),
    );
  }
}

/// Empty-state text used by search / library lists.
class KgEmptyView extends StatelessWidget {
  const KgEmptyView(
    this.message, {
    super.key,
    this.icon = Icons.music_note_rounded,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          28,
          24,
          28,
          24 + PlaybackInsets.bottomOf(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (constraints.maxHeight >= 200) ...[
              _StatusIcon(icon),
              const SizedBox(height: 16),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: KgColors.of(context).textMuted),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    ),
  );
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: KgColors.of(context).surface,
    ),
    child: Icon(icon, color: KgColors.of(context).textMuted, size: 30),
  );
}
