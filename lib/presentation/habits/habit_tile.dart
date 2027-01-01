import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';
import '../providers.dart';
import '../widgets/progress.dart';
import 'habit_dialog.dart';
import 'history_dialog.dart';

String describeSchedule(HabitNode h) => switch (h.row.frequencyType) {
      FrequencyType.daily => 'Daily',
      FrequencyType.weekly => 'Weekly',
      FrequencyType.multiplePerWeek => '${h.row.targetCount} times per week',
      FrequencyType.custom => h.row.intervalDays != null
          ? 'Every ${h.row.intervalDays} days'
          : h.row.weekdays!
              .split(',')
              .map((d) => weekdayNames[int.parse(d) - 1])
              .join(', '),
    };

/// A habit that toggles for today when clicked, with history, edit and delete.
class HabitTile extends ConsumerWidget {
  const HabitTile(this.habit, {super.key});
  final HabitNode habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = dateKey(now);
    final done = habit.completions.contains(today);
    final started = habit.row.startDate.compareTo(today) <= 0;
    final recent = editableDates(now, habit.row.startDate)
        .where(habit.completions.contains)
        .length;
    final score = ref.watch(scoresProvider).value?[habit.row.id];
    final completions = ref.read(completionRepositoryProvider);
    final repo = ref.read(hierarchyRepositoryProvider);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        // The whole row, including the check mark, toggles today.
        onTap: done
            ? () => completions.remove(habit.row.id, today)
            : started
                ? () => completions.add(habit.row.id, today)
                : null,
        leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? Theme.of(context).colorScheme.primary : null),
        title: Text(habit.row.name),
        subtitle: Text(
            '${describeSchedule(habit)}  ·  $recent done in the last 7 days'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(formatPercent(score)),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'History',
              onPressed: () => showHistoryDialog(context, habit.row.id),
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: 'Edit',
              onPressed: () async {
                final input = await showHabitDialog(context, habit: habit);
                if (input != null) await repo.updateHabit(habit.row.id, input);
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
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete')),
                    ],
                  ),
                );
                if (yes == true) await repo.deleteHabit(habit.row.id);
              },
              icon: const Icon(Icons.delete),
            ),
          ],
        ),
      ),
    );
  }
}
