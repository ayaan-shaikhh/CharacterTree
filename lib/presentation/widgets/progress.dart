import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/score_engine.dart';

export '../../domain/score_engine.dart' show formatPercent;

const _motion = Duration(milliseconds: 220);

class ScoreRing extends StatelessWidget {
  const ScoreRing(
      {super.key, required this.score, this.size = 72, this.showText = true});
  final double? score;
  final double size;
  final bool showText;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Last 7 days: ${formatPercent(score)}',
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (score ?? 0) / 100),
            duration: _motion,
            builder: (context, value, _) => Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: value,
                  strokeWidth: size / 10,
                  backgroundColor: AppColors.lavender.withValues(alpha: 0.35),
                ),
                if (showText)
                  Center(
                    child: Text(formatPercent(score),
                        style: Theme.of(context).textTheme.labelMedium),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// An attribute or activity with its progress bar.
class ScoreCard extends StatelessWidget {
  const ScoreCard({
    super.key,
    this.leading,
    required this.title,
    required this.detail,
    required this.score,
    required this.color,
    required this.onTap,
  });
  final Widget? leading;
  final String title, detail;
  final double? score;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: leading,
          title: Text(title),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(detail),
              const SizedBox(height: Gap.s),
              TweenAnimationBuilder<double>(
                tween: Tween(end: (score ?? 0) / 100),
                duration: _motion,
                builder: (context, value, _) =>
                    LinearProgressIndicator(value: value, color: color),
              ),
            ],
          ),
          trailing: Text(formatPercent(score)),
          onTap: onTap,
        ),
      );
}
