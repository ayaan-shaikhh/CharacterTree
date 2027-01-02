import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'core/theme/app_theme.dart';
import 'presentation/shell/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  await windowManager.setMinimumSize(const Size(1100, 720)); // SHL-4
  runApp(const ProviderScope(child: CharacterBuildingApp()));
}

class CharacterBuildingApp extends StatelessWidget {
  const CharacterBuildingApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CharacterGrid',
        theme: buildLightTheme(),
        home: const AppShell(),
      );
}
