import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../habits/habit_tile.dart';
import '../habits/habit_dialog.dart';
import '../providers.dart';
import 'dialogs.dart';

/// Details of the selected character, attribute or activity.
class Workspace extends ConsumerWidget {
  const Workspace(this.tree, {super.key});
  final List<CharacterNode> tree;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectionProvider);
    for (final c in tree) {
      if (c.row.id == id) return _character(context, ref, c);
      for (final a in c.attributes) {
        if (a.row.id == id) return _attribute(context, ref, a);
        for (final x in a.activities) {
          if (x.row.id == id) return _activity(context, ref, x);
        }
      }
    }
    return const Center(child: Text('Select an item, or create a character.'));
  }

  Widget _character(BuildContext context, WidgetRef ref, CharacterNode c) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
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
              final weights = await showWeightsDialog(context, c.attributes);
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
          ListTile(
            leading: Icon(nodeIcons[a.row.icon], color: Color(a.row.color)),
            title: Text(a.row.name),
            trailing: Text('Weight ${a.row.weight}%'),
            onTap: () => ref.read(selectionProvider.notifier).select(a.row.id),
          ),
      ],
    );
  }

  Widget _attribute(BuildContext context, WidgetRef ref, AttributeNode a) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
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
          ListTile(
            title: Text(x.row.name),
            trailing: Text('${x.habits.length} habits'),
            onTap: () => ref.read(selectionProvider.notifier).select(x.row.id),
          ),
      ],
    );
  }

  Widget _activity(BuildContext context, WidgetRef ref, ActivityNode x) {
    final repo = ref.read(hierarchyRepositoryProvider);
    return _Page(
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
    required this.subtitle,
    this.icon,
    this.color,
    required this.onEdit,
    required this.onDelete,
    required this.actions,
    required this.children,
  });

  final String title, subtitle;
  final String? icon;
  final int? color;
  final VoidCallback onEdit, onDelete;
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
            IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(Icons.edit)),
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
