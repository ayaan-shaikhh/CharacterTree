import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/score_engine.dart';
import '../providers.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime d) {
  final year = d.year == DateTime.now().year ? '' : ' ${d.year}';
  return '${d.day} ${_months[d.month - 1]}$year';
}

String rangeLabel(DateSpan? span) => span == null
    ? 'Rolling 7 Days'
    : '${shortDate(span.from)} – ${shortDate(span.to)}';

DateSpan effectiveSpan(DateSpan? span) {
  final now = DateTime.now();
  return span ?? DateSpan.last7(day(now.year, now.month, now.day));
}

/// Shows the active range, opens the From / To picker and resets it (UI-6).
class DateRangeButton extends ConsumerWidget {
  const DateRangeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(dateRangeProvider);

    Future<void> pick() async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final current = effectiveSpan(range);
      DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(today.year - 1, today.month, today.day),
        lastDate: today,
        initialDateRange:
            DateTimeRange(start: local(current.from), end: local(current.to)),
      );
      if (picked == null) return;
      final from = picked.start, to = picked.end;
      ref.read(dateRangeProvider.notifier).select(DateSpan(
          day(from.year, from.month, from.day),
          day(to.year, to.month, to.day)));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          onPressed: pick,
          icon: const Icon(Icons.date_range, size: 18),
          label: Text(rangeLabel(range)),
        ),
        if (range != null)
          TextButton(
            onPressed: () => ref.read(dateRangeProvider.notifier).select(null),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.emeraldDark),
            child: const Text('Last 7 days'),
          ),
      ],
    );
  }
}
