import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class HabitRow extends StatelessWidget {
  const HabitRow({super.key, required this.title, required this.subtitle, required this.trailing, required this.done, required this.color});
  final String title, subtitle, trailing;
  final bool done;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: subtle))),
        child: Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: done ? color : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: done ? color : border, width: 2),
            ),
            child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ink)),
              Text(subtitle, style: const TextStyle(fontSize: 13, color: muted)),
            ]),
          ),
          Text(trailing, style: const TextStyle(fontSize: 13, color: muted)),
        ]),
      );
}
