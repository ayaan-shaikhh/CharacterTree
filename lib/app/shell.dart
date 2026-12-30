import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../screens/character/character_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/progress/progress_screen.dart';
import '../widgets/sidebar.dart';
import 'destinations.dart';

/// Sidebar + content. [_selected] is [kDashboard], [kProgress], or a character index.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _selected = kDashboard; // -1

  Widget _page() {
    if (_selected == kDashboard) {
      return DashboardScreen(onOpenCharacter: (i) => setState(() => _selected = i));
    }
    if (_selected == kProgress) return const ProgressScreen();
    return CharacterScreen(
      character: characters[_selected],
      onBack: () => setState(() => _selected = kDashboard),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Row(children: [
          Sidebar(selected: _selected, onSelect: (i) => setState(() => _selected = i)),
          Expanded(child: _page()),
        ]),
      );
}
