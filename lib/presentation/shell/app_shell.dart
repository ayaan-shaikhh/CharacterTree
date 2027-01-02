import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../../data/templates.dart';
import '../hierarchy/dialogs.dart';
import '../habits/habits_page.dart';
import '../hierarchy/workspace.dart';
import '../providers.dart';
import '../settings/settings_page.dart';
import '../widgets/date_range.dart';
import '../widgets/progress.dart';

enum _Page { dashboard, habits, settings }

const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.emerald, Color(0xFF0D9488)],
);

/// Sidebar, top header and a centred content column.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  _Page _page = _Page.dashboard;

  void _open(String? id) {
    ref.read(selectionProvider.notifier).select(id);
    setState(() => _page = _Page.dashboard);
  }

  Future<void> _newCharacter() async {
    // -1 means a blank character.
    final choice = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('New character'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, -1),
            child: const ListTile(
              leading: Icon(Icons.add),
              title: Text('Start from scratch'),
            ),
          ),
          for (final (i, t) in characterTemplates.indexed)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: ListTile(
                leading: Icon(nodeIcons[t.icon], color: Color(t.color)),
                title: Text(t.name),
                subtitle: Text(t.description),
              ),
            ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice >= 0) {
      final id = await createFromTemplate(
          ref.read(hierarchyRepositoryProvider), characterTemplates[choice]);
      if (mounted) _open(id);
      return;
    }
    final f = await showNodeDialog(
      context,
      title: 'New character',
      hasDescription: true,
    );
    if (f == null) return;
    final id = await ref
        .read(hierarchyRepositoryProvider)
        .createCharacter(
          name: f.name,
          description: f.description,
          icon: f.icon,
          color: f.color,
        );
    if (mounted) _open(id);
  }

  String _title(List<CharacterNode> tree, String? selected) {
    if (_page == _Page.habits) return 'Habit Management';
    if (_page == _Page.settings) return 'Settings';
    for (final c in tree) {
      if (c.row.id == selected) return c.row.name;
      for (final a in c.attributes) {
        if (a.row.id == selected) return a.row.name;
        for (final x in a.activities) {
          if (x.row.id == selected) return x.row.name;
        }
      }
    }
    return 'Dashboard';
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(treeProvider);
    final tree = async.value ?? <CharacterNode>[];
    final selected = ref.watch(selectionProvider);

    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Icons only on narrower windows.
          MediaQuery.sizeOf(context).width < 1200
              ? _rail(tree, selected)
              : _sidebar(tree, selected),
          Expanded(
            child: Column(
              children: [
                _header(_title(tree, selected)),
                Expanded(
                  child: switch (_page) {
                    _Page.dashboard => async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('$e')),
                      data: (data) => Workspace(data),
                    ),
                    _Page.habits => async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('$e')),
                      data: (data) => HabitsPage(data),
                    ),
                    _Page.settings => const SettingsPage(),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Container(
    height: 64,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    alignment: Alignment.center,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.l),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          const DateRangeButton(),
          const SizedBox(width: Gap.s),
          FilledButton.icon(
            onPressed: _newCharacter,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Character'),
          ),
        ],
      ),
    ),
  );

  Widget _rail(List<CharacterNode> tree, String? selected) {
    Widget nav(_Page page, IconData icon, String label) => IconButton(
          tooltip: label,
          isSelected: _page == page,
          style: IconButton.styleFrom(
            backgroundColor: _page == page ? AppColors.ink : null,
            foregroundColor: _page == page ? Colors.white : AppColors.muted,
          ),
          onPressed: () {
            ref.read(selectionProvider.notifier).select(null);
            setState(() => _page = page);
          },
          icon: Icon(icon),
        );

    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: Gap.m),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        children: [
          nav(_Page.dashboard, Icons.home_outlined, 'Dashboard'),
          nav(_Page.habits, Icons.checklist, 'Habits'),
          nav(_Page.settings, Icons.settings_outlined, 'Settings'),
          const Divider(height: Gap.l),
          Expanded(
            child: ListView(
              children: [
                for (final c in tree)
                  IconButton(
                    tooltip: c.row.name,
                    style: IconButton.styleFrom(
                        backgroundColor:
                            selected == c.row.id ? AppColors.soft : null),
                    onPressed: () => _open(c.row.id),
                    icon: Icon(nodeIcons[c.row.icon], color: Color(c.row.color)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebar(List<CharacterNode> tree, String? selected) {
    final scores = ref.watch(scoresProvider).value ?? const {};

    Widget nav(_Page page, IconData icon, String label) {
      final active = _page == page;
      final color = active ? Colors.white : AppColors.muted;
      return Padding(
        padding: const EdgeInsets.only(bottom: Gap.xs),
        child: Material(
          color: active ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              ref.read(selectionProvider.notifier).select(null);
              setState(() => _page = page);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 256,
      padding: const EdgeInsets.all(Gap.m),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: _brandGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Character',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Identity Growth',
                    style: TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: Gap.l),
          nav(_Page.dashboard, Icons.home_outlined, 'Dashboard'),
          nav(_Page.habits, Icons.checklist, 'Habits'),
          nav(_Page.settings, Icons.settings_outlined, 'Settings'),
          const SizedBox(height: Gap.l),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'CHARACTERS',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: AppColors.faint,
                  ),
                ),
              ),
              TextButton(
                onPressed: _newCharacter,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.emeraldDark,
                ),
                child: const Text('+ New'),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              children: [
                for (final c in tree)
                  Material(
                    color: selected == c.row.id
                        ? AppColors.soft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _open(c.row.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 4,
                              backgroundColor: Color(c.row.color),
                            ),
                            const SizedBox(width: Gap.s),
                            Expanded(
                              child: Text(
                                c.row.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Text(
                              formatPercent(scores[c.row.id]),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(c.row.color),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '●  Offline-First Local Storage',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.emeraldDark,
                  ),
                ),
                SizedBox(height: Gap.xs),
                Text(
                  '"Small habits build attributes. Attributes build character."',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
