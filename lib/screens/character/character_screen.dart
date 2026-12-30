import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/sample_data.dart';
import '../../widgets/widgets.dart';

/// Three panes: overview ring + trend, attribute list, selected attribute detail.
class CharacterScreen extends StatefulWidget {
  const CharacterScreen({super.key, required this.character, required this.onBack});
  final Character character;
  final VoidCallback onBack;

  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen> {
  int _attr = 0;

  @override
  void didUpdateWidget(CharacterScreen old) {
    super.didUpdateWidget(old);
    if (old.character != widget.character) _attr = 0;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final selected = c.attributes[_attr];
    return Column(children: [
      TopBar(
        crumb: 'Dashboard ›',
        title: c.name,
        actions: const [DarkButton('Edit', outlined: true), DarkButton('+ Add attribute')],
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _Overview(character: c)),
            const SizedBox(width: 24),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Attributes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
                const SizedBox(height: 12),
                for (var i = 0; i < c.attributes.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      padding: 16,
                      selected: i == _attr,
                      borderColor: c.color,
                      onTap: () => setState(() => _attr = i),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(c.attributes[i].name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ink)),
                          Text('${c.attributes[i].score.round()}%', style: const TextStyle(fontSize: 14, color: ink)),
                        ]),
                        const SizedBox(height: 2),
                        Text('Weight ${c.attributes[i].weight}% · ${c.attributes[i].activities.length} activities',
                            style: const TextStyle(fontSize: 13, color: muted)),
                        const SizedBox(height: 10),
                        ProgressBar(percent: c.attributes[i].score, color: c.color),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 24),
            SizedBox(width: 360, child: _Detail(attribute: selected, color: c.color)),
          ]),
        ),
      ),
    ]);
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.character});
  final Character character;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(children: [
          Ring(percent: character.score, color: character.color, size: 190),
          const SizedBox(height: 18),
          const Text('Overall progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 6),
          Text(character.description, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: muted, height: 1.4)),
          const SizedBox(height: 18),
          const Align(alignment: Alignment.centerLeft, child: Text('Last 7 days', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink))),
          const SizedBox(height: 12),
          TrendBars(values: character.trend, color: character.color.withOpacity(0.4), height: 90),
        ]),
      );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.attribute, required this.color});
  final Attribute attribute;
  final Color color;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SELECTED ATTRIBUTE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.7, color: muted)),
          const SizedBox(height: 4),
          Text('${attribute.name} · ${attribute.score.round()}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 12),
          for (final a in attribute.activities)
            HabitRow(
              title: a.name,
              subtitle: a.habits.length == 1
                  ? '${a.habits.first.completed} / ${a.habits.first.target} sessions'
                  : '${a.habits.where((h) => h.completed >= h.target).length} / ${a.habits.length} habits complete',
              trailing: '${a.score.round()}%',
              done: a.score >= 100,
              color: color,
            ),
          const SizedBox(height: 16),
          const Row(children: [
            Expanded(child: DarkButton('+ Log habit')),
            SizedBox(width: 8),
            DarkButton('Edit', outlined: true),
          ]),
        ]),
      );
}
