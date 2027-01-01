import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../habits/habit_dialog.dart';
import '../habits/habit_tile.dart';
import '../providers.dart';
import '../widgets/cards.dart';
import '../widgets/progress.dart';
import '../widgets/trend_chart.dart';
import 'dashboard.dart';
import 'dialogs.dart';

/// The dashboard, or the selected character, attribute or activity.
class Workspace extends ConsumerWidget {
  const Workspace(this.tree, {super.key});
  final List<CharacterNode> tree;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectionProvider);
    final scores = ref.watch(scoresProvider).value ?? const {};
    for (final c in tree) {
      if (c.row.id == id) return _character(context, ref, c, scores);
      for (final a in c.attributes) {
        if (a.row.id == id) return _attribute(context, ref, c, a, scores);
        for (final x in a.activities) {
          if (x.row.id == id) return _activity(context, ref, c, a, x, scores);
        }
      }
    }
    return Dashboard(tree, scores);
  }

  Widget _character(
    BuildContext context,
    WidgetRef ref,
    CharacterNode c,
    Map<String, double?> scores,
  ) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      ref: ref,
      id: c.row.id,
      crumbs: const [],
      badge: 'Character Identity',
      accent: Color(c.row.color),
      score: scores[c.row.id],
      title: c.row.name,
      subtitle: c.row.description,
      icon: c.row.icon,
      color: c.row.color,
      onEdit: () async {
        final f = await showNodeDialog(
          context,
          title: 'Edit character',
          hasDescription: true,
          initial: (
            name: c.row.name,
            description: c.row.description,
            icon: c.row.icon,
            color: c.row.color,
          ),
        );
        if (f == null) return;
        await repo.updateCharacter(
          c.row.id,
          name: f.name,
          description: f.description,
          icon: f.icon,
          color: f.color,
        );
      },
      onDelete: () async {
        if (await confirmDelete(context, c.row.name)) {
          await repo.deleteCharacter(c.row.id);
        }
      },
      actions: [
        if (c.attributes.isNotEmpty)
          OutlinedButton(
            onPressed: () async {
              final weights = await showWeightsDialog(
                context,
                'Attribute weights',
                [
                  for (final a in c.attributes)
                    (id: a.row.id, name: a.row.name, weight: a.row.weight),
                ],
              );
              if (weights != null) await repo.saveWeights(weights);
            },
            child: const Text('Edit weights'),
          ),
        FilledButton(
          onPressed: () async {
            final f = await showNodeDialog(context, title: 'New attribute');
            if (f == null) return;
            await repo.createAttribute(
              c.row.id,
              name: f.name,
              icon: f.icon,
              color: f.color,
            );
          },
          child: const Text('Add attribute'),
        ),
      ],
      children: [
        const SectionTitle('Attributes'),
        CardGrid(
          children: [
            for (final a in c.attributes)
              AppCard(
                onTap: () =>
                    ref.read(selectionProvider.notifier).select(a.row.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(nodeIcons[a.row.icon], color: Color(a.row.color)),
                        const SizedBox(width: Gap.s),
                        Expanded(
                          child: Text(a.row.name, style: cardTitleStyle),
                        ),
                        Text(
                          formatPercent(scores[a.row.id]),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(c.row.color),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Weight: ${a.row.weight}% • ${a.activities.length} activities',
                      style: mutedStyle,
                    ),
                    const SizedBox(height: 12),
                    ScoreBar(
                      score: scores[a.row.id],
                      color: Color(c.row.color),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _attribute(
    BuildContext context,
    WidgetRef ref,
    CharacterNode c,
    AttributeNode a,
    Map<String, double?> scores,
  ) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      ref: ref,
      id: a.row.id,
      crumbs: [(c.row.id, c.row.name)],
      badge: 'Attribute',
      accent: Color(c.row.color),
      score: scores[a.row.id],
      title: a.row.name,
      subtitle: 'Weight ${a.row.weight}%',
      icon: a.row.icon,
      color: a.row.color,
      onEdit: () async {
        final f = await showNodeDialog(
          context,
          title: 'Edit attribute',
          initial: (
            name: a.row.name,
            description: '',
            icon: a.row.icon,
            color: a.row.color,
          ),
        );
        if (f == null) return;
        await repo.updateAttribute(
          a.row.id,
          name: f.name,
          icon: f.icon,
          color: f.color,
        );
      },
      onDelete: () async {
        if (await confirmDelete(context, a.row.name)) {
          await repo.deleteAttribute(a.row.id);
        }
      },
      actions: [
        FilledButton(
          onPressed: () async {
            final f = await showNodeDialog(
              context,
              title: 'New activity',
              hasStyle: false,
            );
            if (f != null) await repo.createActivity(a.row.id, name: f.name);
          },
          child: const Text('Add activity'),
        ),
      ],
      children: [
        const SectionTitle('Activities'),
        CardGrid(
          columns: 3,
          children: [
            for (final x in a.activities)
              AppCard(
                onTap: () =>
                    ref.read(selectionProvider.notifier).select(x.row.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.row.name, style: cardTitleStyle),
                              Text(
                                '${x.habits.length} habits',
                                style: mutedStyle,
                              ),
                            ],
                          ),
                        ),
                        ScoreRing(
                          score: scores[x.row.id],
                          size: 52,
                          color: Color(c.row.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.s),
                    for (final h in x.habits)
                      InkWell(
                        onTap:
                            h.row.startDate.compareTo(
                                  dateKey(DateTime.now()),
                                ) <=
                                0
                            ? () => toggleToday(ref, h)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                          child: Row(
                            children: [
                              CheckDot(
                                done: h.completions.contains(
                                  dateKey(DateTime.now()),
                                ),
                                color: Color(c.row.color),
                                size: 18,
                              ),
                              const SizedBox(width: Gap.s),
                              Expanded(
                                child: Text(
                                  h.row.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: mutedStyle,
                                ),
                              ),
                              Text(
                                formatPercent(scores[h.row.id]),
                                style: mutedStyle,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _activity(
    BuildContext context,
    WidgetRef ref,
    CharacterNode c,
    AttributeNode a,
    ActivityNode x,
    Map<String, double?> scores,
  ) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      ref: ref,
      id: x.row.id,
      crumbs: [(c.row.id, c.row.name), (a.row.id, a.row.name)],
      badge: 'Activity',
      accent: Color(c.row.color),
      score: scores[x.row.id],
      title: x.row.name,
      subtitle: '',
      onEdit: () async {
        final f = await showNodeDialog(
          context,
          title: 'Edit activity',
          hasStyle: false,
          initial: (
            name: x.row.name,
            description: '',
            icon: 'person',
            color: 0,
          ),
        );
        if (f != null) await repo.updateActivity(x.row.id, name: f.name);
      },
      onDelete: () async {
        if (await confirmDelete(context, x.row.name)) {
          await repo.deleteActivity(x.row.id);
        }
      },
      actions: [
        FilledButton(
          onPressed: () async {
            final input = await showHabitDialog(context);
            if (input != null) await repo.createHabit(x.row.id, input);
          },
          child: const Text('Add habit'),
        ),
      ],
      children: [
        for (final h in x.habits)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HabitTile(
              h,
              color: Color(c.row.color),
              key: ValueKey(h.row.id),
            ),
          ),
        if (x.habits.isEmpty) const Text('No habits yet.'),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.ref,
    required this.id,
    required this.crumbs,
    required this.badge,
    required this.accent,
    required this.title,
    required this.score,
    required this.subtitle,
    this.icon,
    this.color,
    required this.onEdit,
    required this.onDelete,
    required this.actions,
    required this.children,
  });

  final WidgetRef ref;
  final List<(String id, String name)> crumbs;
  final String id, badge, title, subtitle;
  final Color accent;
  final double? score;
  final String? icon;
  final int? color;
  final VoidCallback onEdit, onDelete;
  final List<Widget> actions, children;

  @override
  Widget build(BuildContext context) {
    void open(String? id) => ref.read(selectionProvider.notifier).select(id);

    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Gap.m,
          runSpacing: Gap.s,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () => open(null),
                  child: const Text('Dashboard'),
                ),
                for (final (id, name) in crumbs) ...[
                  const Text('/', style: mutedStyle),
                  TextButton(onPressed: () => open(id), child: Text(name)),
                ],
              ],
            ),
            Wrap(
              spacing: Gap.s,
              children: [
                OutlinedButton(onPressed: onEdit, child: const Text('Edit')),
                OutlinedButton(
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.rose,
                  ),
                  child: const Text('Delete'),
                ),
                ...actions,
              ],
            ),
          ],
        ),
        const SizedBox(height: Gap.l),
        AppCard(
          padding: 24,
          child: Row(
            children: [
              ScoreRing(score: score, size: 120, color: accent),
              const SizedBox(width: Gap.l),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(badge, color: accent),
                    const SizedBox(height: Gap.s),
                    Row(
                      children: [
                        if (icon != null) ...[
                          Icon(nodeIcons[icon], color: Color(color!)),
                          const SizedBox(width: Gap.s),
                        ],
                        Expanded(child: Text(title, style: titleStyle)),
                      ],
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Gap.m),
        TrendChart(id: id, color: accent),
        const SizedBox(height: Gap.l),
        ...children,
      ],
    );
  }
}
