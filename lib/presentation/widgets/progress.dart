import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/score_engine.dart';

export '../../domain/score_engine.dart' show formatPercent;

const _motion = Duration(milliseconds: 220);

class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    this.size = 80,
    this.color = AppColors.emerald,
  });
  final double? score;
  final double size;
  final Color color;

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
            Padding(
              padding: EdgeInsets.all(size / 22),
              child: CircularProgressIndicator(
                value: value,
                color: color,
                strokeWidth: size / 11,
                strokeCap: StrokeCap.round,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
            Center(
              child: Padding(
                padding: EdgeInsets.all(size / 7),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatPercent(score),
                    style: TextStyle(
                      fontSize: size / 5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.score, required this.color});
  final double? score;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: (score ?? 0) / 100),
    duration: _motion,
    builder: (context, value, _) => LinearProgressIndicator(
      value: value,
      minHeight: 10,
      color: color,
      backgroundColor: AppColors.soft,
      borderRadius: BorderRadius.circular(99),
    ),
  );
}
