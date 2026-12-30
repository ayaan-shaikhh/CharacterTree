import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.percent, required this.color});
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: LinearProgressIndicator(
          value: percent / 100,
          minHeight: 8,
          backgroundColor: line,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      );
}
