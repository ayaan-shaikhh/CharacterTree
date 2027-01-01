import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';
import '../../core/theme/app_theme.dart';
import '../providers.dart';
import '../widgets/cards.dart';
import '../widgets/date_range.dart';
import '../widgets/progress.dart';
import 'habit_dialog.dart';
import 'history_dialog.dart';

String describeSchedule(HabitNode h) => switch (h.row.frequencyType) {
  FrequencyType.daily => 'Daily',
  FrequencyType.weekly => 'Weekly',
  FrequencyType.multiplePerWeek => '${h.row.targetCount} times per week',
  FrequencyType.custom =>
    h.row.intervalDays != null
        ? 'Every ${h.row.intervalDays} days'
        : h.row.weekdays!
              .split(',')
              .map((d) => weekdayNames[int.parse(d) - 1])
              .join(', '),
};

void toggleToday(WidgetRef ref, HabitNode habit) {
  final today = dateKey(DateTime.now());
  final log = ref.read(completionRepositoryProvider);
  habit.completions.contains(today)
      ? log.remove(habit.row.id, today)
      : log.add(habit.row.id, today);
}

/// Round check mark used wherever a habit can be ticked.
class CheckDot extends StatelessWidget {
  const CheckDot({
    super.key,
    required this.done,
    required this.color,
    this.size = 24,
  });
  final bool done;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? color : null,
      border: Border.all(
        color: done ? color : const Color(0xFFCBD5E1),
        width: 2,
      ),
    ),
    child: done
        ? Icon(Icons.check, size: size * 0.6, color: Colors.white)
        : null,
  );
}

/// A habit that toggles for today when clicked, with history, edit and delete.
class HabitTile extends ConsumerWidget {
  const HabitTile(this.habit, {super.key, required this.color});
  final HabitNode habit;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = dateKey(now);
    final done = habit.completions.contains(today);
    final started = habit.row.startDate.compareTo(today) <= 0;
    final range = ref.watch(dateRangeProvider);
    final span = effectiveSpan(range);
    final from = dateKey(span.from), to = dateKey(span.to);
    final recent = habit.completions
        .where((d) => d.compareTo(from) >= 0 && d.compareTo(to) <= 0)
        .length;
    final score = ref.watch(scoresProvider).value?[habit.row.id];
    final repo = ref.read(hierarchyRepositoryProvider);

    return AppCard(
      onTap: started ? () => toggleToday(ref, habit) : null,
      child: Column(
        children: [
          Row(
            children: [
              CheckDot(done: done, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Gap.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(habit.row.name, style: cardTitleStyle),
                        Pill(describeSchedule(habit)),
                      ],
                    ),
                    Text(
                      '$recent done · ${rangeLabel(range)} • Score: ${formatPercent(score)}',
                      style: mutedStyle,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'History',
                onPressed: () => showHistoryDialog(context, habit.row.id),
                icon: const Icon(Icons.history),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () async {
                  final input = await showHabitDialog(context, habit: habit);
                  if (input != null)
                    await repo.updateHabit(habit.row.id, input);
                },
                icon: const Icon(Icons.edit),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('Delete ${habit.row.name}?'),
                      content: const Text('Past scores will not change.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (yes == true) await repo.deleteHabit(habit.row.id);
                },
                icon: const Icon(Icons.delete),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ScoreBar(score: score, color: color),
        ],
      ),
    );
  }
}
