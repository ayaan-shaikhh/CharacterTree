import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../providers.dart';

Future<void> showHistoryDialog(BuildContext context, String habitId) =>
    showDialog(context: context, builder: (_) => _HistoryDialog(habitId));

/// The last 7 days can be changed; older completions are read-only.
class _HistoryDialog extends ConsumerWidget {
  const _HistoryDialog(this.habitId);
  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    HabitNode? habit;
    for (final c in ref.watch(treeProvider).value ?? <CharacterNode>[]) {
      for (final a in c.attributes) {
        for (final x in a.activities) {
          for (final h in x.habits) {
            if (h.row.id == habitId) habit = h;
          }
        }
      }
    }
    if (habit == null) return const SizedBox.shrink();
    final found = habit;
    final editable = editableDates(DateTime.now(), found.row.startDate);
    final older = found.completions.where((d) => !editable.contains(d)).toList()
      ..sort((a, b) => b.compareTo(a));
    final repo = ref.read(completionRepositoryProvider);

    return AlertDialog(
      title: Text(found.row.name),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final date in editable)
                CheckboxListTile(
                  title: Text(date),
                  value: found.completions.contains(date),
                  onChanged: (on) => on == true
                      ? repo.add(habitId, date)
                      : repo.remove(habitId, date),
                ),
              if (older.isNotEmpty) const Divider(),
              for (final date in older)
                ListTile(
                  dense: true,
                  title: Text(date),
                  trailing: const Icon(Icons.lock_outline, size: 16),
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
