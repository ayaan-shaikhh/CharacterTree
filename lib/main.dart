import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'presentation/providers.dart';

void main() => runApp(const ProviderScope(child: CharacterBuildingApp()));

class CharacterBuildingApp extends StatelessWidget {
  const CharacterBuildingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Character Building',
        theme: buildLightTheme(),
        home: const FoundationCheckScreen(),
      );
}

/// Temporary V0.1 screen to confirm that data survives a restart.
class FoundationCheckScreen extends ConsumerWidget {
  const FoundationCheckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('V0.1 database check')),
      body: ref.watch(charactersProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (rows) => ListView(
              padding: const EdgeInsets.all(Gap.m),
              children: [
                for (final c in rows) ListTile(title: Text(c.name), subtitle: Text(c.id)),
              ],
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ref.read(characterRepositoryProvider).create(
              name: 'Test character',
              icon: 'person',
              color: AppColors.indigo.toARGB32(),
            ),
        label: const Text('Add test record'),
      ),
    );
  }
}
