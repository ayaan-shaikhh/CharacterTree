import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../providers.dart';
import 'cards.dart';
import 'date_range.dart';
import 'progress.dart';

/// One bar per date in the range: the 7-day score ending on that date.
class TrendChart extends ConsumerWidget {
  const TrendChart({super.key, required this.id, required this.color});
  final String id;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(trendProvider).value ?? [];
    if (points.isEmpty) return const SizedBox.shrink();
    final gap = points.length > 60 ? 0.0 : 3.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Consistency trend'),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (date, scores) in points)
                  Expanded(
                    child: Tooltip(
                      message:
                          '${shortDate(date)}: ${formatPercent(scores[id])}',
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: gap),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            widthFactor: 1,
                            heightFactor: ((scores[id] ?? 0) / 100)
                                .clamp(0.03, 1.0)
                                .toDouble(),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    scores[id] == null ? AppColors.line : color,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.s),
          Row(
            children: [
              Text(shortDate(points.first.$1), style: mutedStyle),
              const Spacer(),
              Text(shortDate(points.last.$1), style: mutedStyle),
            ],
          ),
        ],
      ),
    );
  }
}
