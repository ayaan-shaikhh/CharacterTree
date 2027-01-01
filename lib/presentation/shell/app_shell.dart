import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../hierarchy/dialogs.dart';
import '../hierarchy/workspace.dart';
import '../providers.dart';
import '../widgets/progress.dart';

/// Navigation rail, hierarchy inspector and workspace (SHL-1 to SHL-3).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _page = 1;
  bool _showInspector = true;

  static const _pages = [
    ('Home', Icons.home),
    ('Characters', Icons.account_tree),
    ('Habits', Icons.checklist),
    ('Settings', Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: true,
            minExtendedWidth: 224,
            selectedIndex: _page,
            onDestinationSelected: (i) => setState(() => _page = i),
            destinations: [
              for (final (label, icon) in _pages)
                NavigationRailDestination(
                    icon: Icon(icon), label: Text(label)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _page == 1
                ? _characters()
                : Center(
                    child: Text('${_pages[_page].$1} arrives in a later step.')),
          ),
        ],
      ),
    );
  }

  Widget _characters() {
    return ref.watch(treeProvider).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (tree) => Row(
            children: [
              if (_showInspector) ...[
                SizedBox(width: 272, child: _inspector(tree)),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Show or hide the hierarchy',
                        icon: const Icon(Icons.view_sidebar),
                        onPressed: () =>
                            setState(() => _showInspector = !_showInspector),
                      ),
                    ),
                    Expanded(child: Workspace(tree)),
                  ],
                ),
              ),
            ],
          ),
        );
  }

  Widget _inspector(List<CharacterNode> tree) {
    final selected = ref.watch(selectionProvider);
    final scores = ref.watch(scoresProvider).value ?? const {};
    void select(String id) => ref.read(selectionProvider.notifier).select(id);

    Widget row(String id, String name, int depth, [Widget? leading]) =>
        ListTile(
          key: ValueKey(id),
          dense: true,
          selected: (selected ?? 'you') == id,
          selectedTileColor: AppColors.lavender.withValues(alpha: 0.35),
          contentPadding: EdgeInsets.only(left: Gap.m + depth * Gap.m),
          leading: leading,
          title: Text(name, overflow: TextOverflow.ellipsis),
          trailing: ScoreRing(score: scores[id], size: 28, showText: false),
          onTap: () => select(id),
        );

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(Gap.m),
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('New character'),
            onPressed: () async {
              final f = await showNodeDialog(context,
                  title: 'New character', hasDescription: true);
              if (f == null) return;
              final id = await ref
                  .read(hierarchyRepositoryProvider)
                  .createCharacter(
                      name: f.name,
                      description: f.description,
                      icon: f.icon,
                      color: f.color);
              if (mounted) select(id);
            },
          ),
        ),
        row('you', 'You', 0, const Icon(Icons.account_circle)),
        for (final c in tree) ...[
          row(c.row.id, c.row.name, 1,
              Icon(nodeIcons[c.row.icon], color: Color(c.row.color))),
          for (final a in c.attributes) ...[
            row(a.row.id, a.row.name, 2,
                Icon(nodeIcons[a.row.icon], color: Color(a.row.color))),
            for (final x in a.activities) row(x.row.id, x.row.name, 3),
          ],
        ],
      ],
    );
  }
}
