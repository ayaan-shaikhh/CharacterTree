import 'package:flutter/material.dart';

class TrendBars extends StatelessWidget {
  const TrendBars({super.key, required this.values, required this.color, this.height = 120});
  final List<int> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final v in values)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                height: height * v / 100,
                decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(4))),
              ),
            ),
        ]),
      );
}
