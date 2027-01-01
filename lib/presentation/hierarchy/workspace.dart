import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../habits/habit_tile.dart';
import '../habits/habit_dialog.dart';
import '../providers.dart';
import '../widgets/progress.dart';
import 'dialogs.dart';

/// Details of "You" or the selected character, attribute or activity.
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
        if (a.row.id == id) return _attribute(context, ref, a, scores);
        for (final x in a.activities) {
          if (x.row.id == id) return _activity(context, ref, x, scores);
        }
      }
    }
    return _you(context, ref, scores);
  }

  Widget _you(
      BuildContext context, WidgetRef ref, Map<String, double?> scores) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      title: 'You',
      subtitle: 'Your overall score across all characters',
      score: scores['you'],
      actions: [
        if (tree.isNotEmpty)
          OutlinedButton(
            onPressed: () async {
              final weights =
                  await showWeightsDialog(context, 'Character weights', [
                for (final c in tree)
                  (id: c.row.id, name: c.row.name, weight: c.row.weight),
              ]);
              if (weights != null) await repo.saveCharacterWeights(weights);
            },
            child: const Text('Edit weights'),
          ),
      ],
      children: [
        for (final c in tree)
          ScoreCard(
            leading: Icon(nodeIcons[c.row.icon], color: Color(c.row.color)),
            title: c.row.name,
            detail: 'Weight ${c.row.weight}%',
            score: scores[c.row.id],
            color: Color(c.row.color),
            onTap: () => ref.read(selectionProvider.notifier).select(c.row.id),
          ),
        if (tree.isEmpty) const Text('Create your first character.'),
      ],
    );
  }

  Widget _character(BuildContext context, WidgetRef ref, CharacterNode c,
      Map<String, double?> scores) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      score: scores[c.row.id],
      title: c.row.name,
      subtitle: c.row.description,
      icon: c.row.icon,
      color: c.row.color,
      onEdit: () async {
        final f = await showNodeDialog(context,
            title: 'Edit character',
            hasDescription: true,
            initial: (
              name: c.row.name,
              description: c.row.description,
              icon: c.row.icon,
              color: c.row.color,
            ));
        if (f == null) return;
        await repo.updateCharacter(c.row.id,
            name: f.name,
            description: f.description,
            icon: f.icon,
            color: f.color);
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
                  context, 'Attribute weights', [
                for (final a in c.attributes)
                  (id: a.row.id, name: a.row.name, weight: a.row.weight),
              ]);
              if (weights != null) await repo.saveWeights(weights);
            },
            child: const Text('Edit weights'),
          ),
        FilledButton(
          onPressed: () async {
            final f = await showNodeDialog(context, title: 'New attribute');
            if (f == null) return;
            await repo.createAttribute(c.row.id,
                name: f.name, icon: f.icon, color: f.color);
          },
          child: const Text('Add attribute'),
        ),
      ],
      children: [
        for (final a in c.attributes)
          ScoreCard(
            leading: Icon(nodeIcons[a.row.icon], color: Color(a.row.color)),
            title: a.row.name,
            detail: 'Weight ${a.row.weight}%',
            score: scores[a.row.id],
            color: Color(a.row.color),
            onTap: () => ref.read(selectionProvider.notifier).select(a.row.id),
          ),
      ],
    );
  }

  Widget _attribute(BuildContext context, WidgetRef ref, AttributeNode a,
      Map<String, double?> scores) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      score: scores[a.row.id],
      title: a.row.name,
      subtitle: 'Weight ${a.row.weight}%',
      icon: a.row.icon,
      color: a.row.color,
      onEdit: () async {
        final f = await showNodeDialog(context,
            title: 'Edit attribute',
            initial: (
              name: a.row.name,
              description: '',
              icon: a.row.icon,
              color: a.row.color,
            ));
        if (f == null) return;
        await repo.updateAttribute(a.row.id,
            name: f.name, icon: f.icon, color: f.color);
      },
      onDelete: () async {
        if (await confirmDelete(context, a.row.name)) {
          await repo.deleteAttribute(a.row.id);
        }
      },
      actions: [
        FilledButton(
          onPressed: () async {
            final f = await showNodeDialog(context,
                title: 'New activity', hasStyle: false);
            if (f != null) await repo.createActivity(a.row.id, name: f.name);
          },
          child: const Text('Add activity'),
        ),
      ],
      children: [
        for (final x in a.activities)
        ...[
          ScoreCard(
            title: x.row.name,
            detail: '${x.habits.length} habits',
            score: scores[x.row.id],
            color: Color(a.row.color),
            onTap: () => ref.read(selectionProvider.notifier).select(x.row.id),
          ),
          for (final h in x.habits)
            Padding(
              padding: const EdgeInsets.only(left: Gap.l),
              child: HabitTile(h, key: ValueKey(h.row.id)),
            ),
        ],
      ],
    );
  }

  Widget _activity(BuildContext context, WidgetRef ref, ActivityNode x,
      Map<String, double?> scores) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
      score: scores[x.row.id],
      title: x.row.name,
      subtitle: '',
      onEdit: () async {
        final f = await showNodeDialog(context,
            title: 'Edit activity',
            hasStyle: false,
            initial: (name: x.row.name, description: '', icon: 'person', color: 0));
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
        for (final h in x.habits) HabitTile(h, key: ValueKey(h.row.id)),
        if (x.habits.isEmpty) const Text('No habits yet.'),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    this.score,
    required this.subtitle,
    this.icon,
    this.color,
    this.onEdit,
    this.onDelete,
    required this.actions,
    required this.children,
  });

  final String title, subtitle;
  final double? score;
  final String? icon;
  final int? color;
  final VoidCallback? onEdit, onDelete;
  final List<Widget> actions, children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(nodeIcons[icon], color: Color(color!), size: 32),
              const SizedBox(width: Gap.m),
            ],
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.headlineMedium),
            ),
            ScoreRing(score: score, size: 72),
            const SizedBox(width: Gap.m),
            if (onEdit != null)
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(Icons.edit)),
            if (onDelete != null)
              IconButton(
                tooltip: 'Delete',
                onPressed: onDelete,
                icon: const Icon(Icons.delete)),
          ],
        ),
        if (subtitle.isNotEmpty) Text(subtitle),
        const SizedBox(height: Gap.m),
        Wrap(spacing: Gap.s, children: actions),
        const SizedBox(height: Gap.m),
        ...children,
      ],
    );
  }
}
