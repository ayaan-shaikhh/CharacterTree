import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = 20, this.borderColor = line, this.selected = false});
  final Widget child;
  final VoidCallback? onTap;
  final double padding;
  final Color borderColor;
  final bool selected;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? borderColor : line, width: selected ? 2 : 1),
            ),
            child: child,
          ),
        ),
      );
}
