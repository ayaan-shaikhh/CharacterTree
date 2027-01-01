import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// White rounded card with a soft shadow, optionally clickable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = 20,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(padding), child: child),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color?.withValues(alpha: 0.12) ?? AppColors.soft,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.muted,
      ),
    ),
  );
}

/// Equal-width columns that drop to fewer when space is tight.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.columns = 2});
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fit = (box.maxWidth / 280).floor().clamp(1, columns);
      final width = (box.maxWidth - Gap.m * (fit - 1)) / fit;
      return Wrap(
        spacing: Gap.m,
        runSpacing: Gap.m,
        children: [for (final c in children) SizedBox(width: width, child: c)],
      );
    },
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
      ],
    ),
  );
}

const titleStyle = TextStyle(fontSize: 24, fontWeight: FontWeight.w700);
const cardTitleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
const mutedStyle = TextStyle(fontSize: 12, color: AppColors.muted);
