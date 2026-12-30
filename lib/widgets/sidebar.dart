import 'package:flutter/material.dart';
import '../app/destinations.dart';
import '../core/theme/app_colors.dart';
import '../data/sample_data.dart';
import '../data/models/models.dart';

/// Left navigation. [selected] is [kDashboard], [kProgress], or a character index.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
        width: 248,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(color: Colors.white, border: Border(right: BorderSide(color: line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(colors: [primary, Color(0xFF6D5FE0)]),
                ),
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Character', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
                Text('Identity Growth', style: TextStyle(fontSize: 11, color: muted)),
              ]),
            ]),
          ),
          _Item(label: 'Dashboard', icon: Icons.grid_view_rounded, on: selected == kDashboard, onTap: () => onSelect(kDashboard)),
          _Item(label: 'Progress', icon: Icons.bar_chart_rounded, on: selected == kProgress, onTap: () => onSelect(kProgress)),
          _Item(label: 'Habits', icon: Icons.check_circle_outline, on: false, onTap: () {}),
          _Item(label: 'Settings', icon: Icons.settings_outlined, on: false, onTap: () {}),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('CHARACTERS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.7, color: muted)),
              GestureDetector(onTap: () {}, child: const Text('+ New', style: TextStyle(fontSize: 12, color: accentText))),
            ]),
          ),
          for (var i = 0; i < characters.length; i++)
            _Item(
              label: characters[i].name.replaceFirst(' Person', ''),
              dot: characters[i].color,
              trailing: '${characters[i].score.round()}%',
              on: selected == i,
              onTap: () => onSelect(i),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: line))),
            child: const Row(children: [
              CircleAvatar(radius: 16, backgroundColor: secondary, child: Text('A', style: TextStyle(color: ink, fontWeight: FontWeight.w600))),
              SizedBox(width: 10),
              Text(userName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ink)),
              Spacer(),
              Text('Rolling 7 days', style: TextStyle(fontSize: 11, color: muted)),
            ]),
          ),
        ]),
      );
}

class _Item extends StatelessWidget {
  const _Item({required this.label, required this.on, required this.onTap, this.icon, this.dot, this.trailing});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? dot;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final fg = on ? Colors.white : ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: on ? primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              if (icon != null) Icon(icon, size: 18, color: fg),
              if (dot != null) Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 2), decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: fg))),
              if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 12, color: on ? secondary : muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
