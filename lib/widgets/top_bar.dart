import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.crumb, required this.actions});
  final String title;
  final String? crumb;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: line))),
        child: Row(children: [
          if (crumb != null) ...[
            Text(crumb!, style: const TextStyle(fontSize: 13, color: muted)),
            const SizedBox(width: 8),
          ],
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink)),
          const Spacer(),
          for (final a in actions) Padding(padding: const EdgeInsets.only(left: 12), child: a),
        ]),
      );
}
