import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';
import '../providers.dart';
import '../widgets/cards.dart';
import '../widgets/progress.dart';
import 'habit_dialog.dart';
import 'habit_tile.dart';
import 'history_dialog.dart';

typedef _Row = ({HabitNode habit, CharacterNode character, String path});

const _frequencies = {
  FrequencyType.daily: 'Daily',
  FrequencyType.weekly: 'Weekly',
  FrequencyType.multiplePerWeek: 'Times per week',
  FrequencyType.custom: 'Custom',
};

/// Searchable, filterable list of every habit (UI-4).
class HabitsPage extends ConsumerStatefulWidget {
  const HabitsPage(this.tree, {super.key});
  final List<CharacterNode> tree;

  @override
  ConsumerState<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends ConsumerState<HabitsPage> {
  String _query = '';
  String? _character;
  FrequencyType? _frequency;

  Future<void> _add() async {
    final activities = [
      for (final c in widget.tree)
        for (final a in c.attributes)
          for (final x in a.activities)
            (id: x.row.id, path: '${c.row.name} • ${a.row.name} • ${x.row.name}'),
    ];
    if (activities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Create an activity first.')));
      return;
    }
    final activity = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Add the habit to'),
        children: [
          for (final a in activities)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, a.id),
              child: Text(a.path),
            ),
        ],
      ),
    );
    if (activity == null || !mounted) return;
    final input = await showHabitDialog(context);
    if (input != null) {
      await ref.read(hierarchyRepositoryProvider).createHabit(activity, input);
    }
  }

  Future<void> _delete(HabitNode h) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${h.row.name}?'),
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
    if (yes == true) {
      await ref.read(hierarchyRepositoryProvider).deleteHabit(h.row.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scores = ref.watch(scoresProvider).value ?? const {};
    final today = dateKey(DateTime.now());
    final query = _query.trim().toLowerCase();
    // The chosen character may have been deleted since.
    final chosen =
        widget.tree.any((c) => c.row.id == _character) ? _character : null;
    final rows = <_Row>[
      for (final c in widget.tree)
        if (chosen == null || c.row.id == chosen)
          for (final a in c.attributes)
            for (final x in a.activities)
              for (final h in x.habits)
                if ((_frequency == null ||
                        h.row.frequencyType == _frequency) &&
                    (query.isEmpty ||
                        '${h.row.name} ${a.row.name} ${x.row.name}'
                            .toLowerCase()
                            .contains(query)))
                  (
                    habit: h,
                    character: c,
                    path: '${c.row.name} • ${a.row.name} • ${x.row.name}',
                  ),
    ];

    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search habits',
                ),
              ),
            ),
            const SizedBox(width: Gap.m),
            FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add habit'),
            ),
          ],
        ),
        const SizedBox(height: Gap.m),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            ChoiceChip(
              label: const Text('All characters'),
              selected: chosen == null,
              onSelected: (_) => setState(() => _character = null),
            ),
            for (final c in widget.tree)
              ChoiceChip(
                label: Text(c.row.name),
                selected: chosen == c.row.id,
                onSelected: (_) => setState(() => _character = c.row.id),
              ),
          ],
        ),
        const SizedBox(height: Gap.s),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            ChoiceChip(
              label: const Text('Any frequency'),
              selected: _frequency == null,
              onSelected: (_) => setState(() => _frequency = null),
            ),
            for (final f in _frequencies.entries)
              ChoiceChip(
                label: Text(f.value),
                selected: _frequency == f.key,
                onSelected: (_) => setState(() => _frequency = f.key),
              ),
          ],
        ),
        const SizedBox(height: Gap.l),
        if (rows.isEmpty) const Text('No habits match.'),
        for (final r in rows) _habit(r, scores, today),
      ],
    );
  }

  Widget _habit(_Row r, Map<String, double?> scores, String today) {
    final h = r.habit;
    final color = Color(r.character.row.color);
    final done = h.completions.contains(today);
    final started = h.row.startDate.compareTo(today) <= 0;
    final count = (scores['done:${h.row.id}'] ?? 0).round();
    final target = (scores['target:${h.row.id}'] ?? 0).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.s),
      child: AppCard(
        padding: 14,
        onTap: started ? () => toggleToday(ref, h) : null,
        child: Row(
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
                      Text(h.row.name, style: cardTitleStyle),
                      Pill(describeSchedule(h)),
                    ],
                  ),
                  Text(r.path,
                      overflow: TextOverflow.ellipsis, style: mutedStyle),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatPercent(scores[h.row.id]),
                    style:
                        TextStyle(fontWeight: FontWeight.w700, color: color)),
                Text('$count of ${target == 0 ? count : target}', style: mutedStyle),
              ],
            ),
            const SizedBox(width: Gap.s),
            IconButton(
              tooltip: 'History',
              onPressed: () => showHistoryDialog(context, h.row.id),
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: 'Edit',
              onPressed: () async {
                final input = await showHabitDialog(context, habit: h);
                if (input != null) {
                  await ref
                      .read(hierarchyRepositoryProvider)
                      .updateHabit(h.row.id, input);
                }
              },
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: () => _delete(h),
              icon: const Icon(Icons.delete),
            ),
          ],
        ),
      ),
    );
  }
}
