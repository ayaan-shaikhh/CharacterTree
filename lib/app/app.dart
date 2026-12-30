import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'shell.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Character Building',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        home: const Shell(),
      );
}
