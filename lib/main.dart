import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'presentation/shell/app_shell.dart';

void main() => runApp(const ProviderScope(child: CharacterBuildingApp()));

class CharacterBuildingApp extends StatelessWidget {
  const CharacterBuildingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CharacterGrid',
        theme: buildLightTheme(),
        home: const AppShell(),
      );
}
