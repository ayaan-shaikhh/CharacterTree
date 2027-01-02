import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../../domain/due.dart';
import '../habits/habit_tile.dart';
import '../providers.dart';
import '../widgets/date_range.dart';
import '../widgets/trend_chart.dart';
import '../widgets/cards.dart';
import '../widgets/progress.dart';
import 'dialogs.dart';

typedef _Entry = ({HabitNode habit, Color color, String path});

/// The "You" level: overall score, characters and today's habits.
class Dashboard extends ConsumerWidget {
  const Dashboard(this.tree, this.scores, {super.key});
  final List<CharacterNode> tree;
  final Map<String, double?> scores;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateKey(DateTime.now());
    final habits = <_Entry>[
      for (final c in tree)
        for (final a in c.attributes)
          for (final x in a.activities)
            for (final h in x.habits)
              if (h.row.startDate.compareTo(today) <= 0)
                (
                  habit: h,
                  color: Color(c.row.color),
                  path: '${c.row.name} • ${a.row.name} • ${x.row.name}',
                ),
    ];
    final pending = habits.where((e) {
      final row = e.habit.row;
      return !e.habit.completions.contains(today) &&
          isDue(
            now: DateTime.now(),
            type: row.frequencyType,
            targetCount: row.targetCount,
            startDate: row.startDate,
            weekdays: row.weekdays,
            intervalDays: row.intervalDays,
            completions: e.habit.completions,
          );
    }).toList();
    final completed = habits
        .where((e) => e.habit.completions.contains(today))
        .toList();
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';

    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Gap.l,
          runSpacing: Gap.m,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  '"Don\'t just complete tasks. Become the person you want to be."',
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
            SizedBox(
              width: 280,
              child: AppCard(
                padding: 16,
                child: Row(
                  children: [
                    ScoreRing(score: scores['you'], size: 68),
                    const SizedBox(width: Gap.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('You · overall', style: mutedStyle),
                          Text(
                            '${completed.length} / ${completed.length + pending.length} habits today',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            rangeLabel(ref.watch(dateRangeProvider)),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.l),
        CardGrid(
          columns: 3,
          children: [
            _kpi('Done today', '${completed.length} of ${completed.length + pending.length}'),
            _kpi('Check-ins · ${rangeLabel(ref.watch(dateRangeProvider))}',
                '${_checkIns()}'),
            _kpi('Strongest character', _strongest()),
          ],
        ),
        const SizedBox(height: Gap.m),
        const TrendChart(id: 'you', color: AppColors.emerald),
        const SizedBox(height: Gap.xl),
        Row(
          children: [
            const Expanded(child: SectionTitle('Your Characters')),
            if (tree.isNotEmpty)
              OutlinedButton(
                onPressed: () async {
                  final weights = await showWeightsDialog(
                    context,
                    'Character weights',
                    [
                      for (final c in tree)
                        (id: c.row.id, name: c.row.name, weight: c.row.weight),
                    ],
                  );
                  if (weights != null) {
                    await ref
                        .read(hierarchyRepositoryProvider)
                        .saveCharacterWeights(weights);
                  }
                },
                child: const Text('Edit weights'),
              ),
          ],
        ),
        const SizedBox(height: Gap.s),
        if (tree.isEmpty) const Text('Create your first character.'),
        CardGrid(children: [for (final c in tree) _character(ref, c)]),
        const SizedBox(height: Gap.xl),
        CardGrid(
          children: [
            _list(
              ref,
              'Pending Today',
              pending,
              today,
              'Nothing pending today.',
            ),
            _list(
              ref,
              'Completed Today',
              completed,
              today,
              'Click any pending habit to record progress.',
            ),
          ],
        ),
      ],
    );
  }

  Widget _kpi(String label, String value) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: mutedStyle),
            const SizedBox(height: Gap.xs),
            Text(value,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
          ],
        ),
      );

  /// Completions of current habits within the selected range.
  int _checkIns() {
    var sum = 0.0;
    for (final e in scores.entries) {
      if (e.key.startsWith('done:')) sum += e.value ?? 0;
    }
    return sum.round();
  }

  String _strongest() {
    CharacterNode? best;
    for (final c in tree) {
      final score = scores[c.row.id];
      if (score != null && (best == null || score > scores[best.row.id]!)) {
        best = c;
      }
    }
    return best?.row.name ?? '—';
  }

  Widget _character(WidgetRef ref, CharacterNode c) {
    final color = Color(c.row.color);
    return AppCard(
      onTap: () => ref.read(selectionProvider.notifier).select(c.row.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill('${c.attributes.length} Attributes', color: color),
                    const SizedBox(height: Gap.s),
                    Text(
                      c.row.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      c.row.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: mutedStyle,
                    ),
                    Text('Weight ${c.row.weight}%', style: mutedStyle),
                  ],
                ),
              ),
              const SizedBox(width: Gap.m),
              ScoreRing(score: scores[c.row.id], color: color),
            ],
          ),
          const Divider(height: Gap.l),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              for (final a in c.attributes.take(3))
                Pill('${a.row.name}: ${formatPercent(scores[a.row.id])}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _list(
    WidgetRef ref,
    String title,
    List<_Entry> items,
    String today,
    String empty,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title, trailing: '${items.length}'),
      if (items.isEmpty) AppCard(child: Text(empty, style: mutedStyle)),
      for (final e in items)
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.s),
          child: AppCard(
            padding: 14,
            onTap: () => toggleToday(ref, e.habit),
            child: Row(
              children: [
                CheckDot(
                  done: e.habit.completions.contains(today),
                  color: e.color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.habit.row.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        e.path,
                        overflow: TextOverflow.ellipsis,
                        style: mutedStyle,
                      ),
                    ],
                  ),
                ),
                Text(
                  formatPercent(scores[e.habit.row.id]),
                  style: TextStyle(fontWeight: FontWeight.w700, color: e.color),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
