import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/export_repository.dart';
import '../../data/templates.dart';
import '../hierarchy/dialogs.dart';
import '../providers.dart';
import '../widgets/cards.dart';

/// Theme, templates, export and reset (UI-5).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    final export = ExportRepository(ref.read(databaseProvider));

    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    Future<void> run(ExportFormat format) async {
      try {
        final folder = await getDownloadsDirectory();
        if (folder == null) {
          say('The Downloads folder was not found.');
          return;
        }
        say('Saved to ${await export.export(format, folder)}');
      } catch (e) {
        say('Export failed: $e');
      }
    }

    Future<void> reset() async {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reset all data?'),
          content: const Text(
              'Every character, habit and completion will be permanently deleted. This cannot be undone. Export your data first if you want a copy.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                style:
                    FilledButton.styleFrom(backgroundColor: AppColors.rose),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete everything')),
          ],
        ),
      );
      if (yes != true) return;
      await export.reset();
      ref.read(selectionProvider.notifier).select(null);
      say('All data was deleted.');
    }

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: Gap.m),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [SectionTitle(title), ...children],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        section('Theme', const [
          Text('Light. The dark theme is coming in a later version.',
              style: mutedStyle),
        ]),
        section('Templates', [
          for (final t in characterTemplates)
            ListTile(
              leading: Icon(nodeIcons[t.icon], color: Color(t.color)),
              title: Text(t.name),
              subtitle: Text(t.description),
              trailing: OutlinedButton(
                onPressed: () async {
                  await createFromTemplate(
                      ref.read(hierarchyRepositoryProvider), t);
                  say('${t.name} was added.');
                },
                child: const Text('Add'),
              ),
            ),
        ]),
        section('Export data', [
          const Text('Files are saved to your Downloads folder.',
              style: mutedStyle),
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: Gap.s,
            children: [
              for (final (format, label) in const [
                (ExportFormat.csv, 'CSV (completion log)'),
                (ExportFormat.sqlite, 'SQLite copy'),
                (ExportFormat.json, 'JSON'),
              ])
                OutlinedButton.icon(
                  onPressed: () => run(format),
                  icon: const Icon(Icons.download, size: 18),
                  label: Text(label),
                ),
            ],
          ),
        ]),
        section('Reset', [
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: reset,
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.rose),
              child: const Text('Reset all data'),
            ),
          ),
        ]),
      ],
    );
  }
}
