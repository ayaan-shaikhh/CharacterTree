import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class DarkButton extends StatelessWidget {
  const DarkButton(this.label, {super.key, this.outlined = false, this.onPressed});
  final String label;
  final bool outlined;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed ?? () {},
        style: TextButton.styleFrom(
          backgroundColor: outlined ? Colors.white : primary,
          foregroundColor: outlined ? ink : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: outlined ? const BorderSide(color: border) : BorderSide.none,
          ),
        ),
        child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}
