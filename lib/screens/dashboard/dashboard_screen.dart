import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/sample_data.dart';
import '../../widgets/widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenCharacter});
  final ValueChanged<int> onOpenCharacter;

  @override
  Widget build(BuildContext context) {
    final today = todaysHabits();
    final done = today.where((t) => t.habit.doneToday).length;
    return Column(children: [
      TopBar(
        title: 'Good morning, $userName',
        actions: const [
          Text(todayLabel, style: TextStyle(fontSize: 13, color: muted)),
          DarkButton('Rolling 7 days', outlined: true),
          DarkButton('+ New character'),
        ],
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(children: [
                Row(children: [
                  for (var i = 0; i < characters.length; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(child: _CharacterCard(character: characters[i], onTap: () => onOpenCharacter(i))),
                  ],
                ]),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text("Today's habits", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
                        Text('$done of ${today.length} done', style: const TextStyle(fontSize: 13, color: muted)),
                      ]),
                      const SizedBox(height: 8),
                      for (final t in today)
                        HabitRow(
                          title: t.habit.name,
                          subtitle: t.path,
                          done: t.habit.doneToday,
                          color: t.color,
                          trailing: t.habit.doneToday ? 'Done' : '${t.habit.completed} / ${t.habit.target} this week',
                        ),
                    ]),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 24),
            SizedBox(width: 340, child: Column(children: const [_WeeklySummary(), SizedBox(height: 24), _Overall()])),
          ]),
        ),
      ),
    ]);
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({required this.character, required this.onTap});
  final Character character;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = character;
    final delta = c.change >= 0 ? 'up ${c.change}' : 'down ${-c.change}';
    return AppCard(
      onTap: onTap,
      child: Row(children: [
        Ring(percent: c.score, color: c.color),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
            const SizedBox(height: 4),
            Text('${c.attributes.length} attributes · $delta this week', style: const TextStyle(fontSize: 13, color: muted)),
          ]),
        ),
      ]),
    );
  }
}

class _WeeklySummary extends StatelessWidget {
  const _WeeklySummary();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Weekly summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
            const SizedBox(height: 14),
            TrendBars(values: characters.first.trend, color: characters.first.color),
            const SizedBox(height: 8),
            const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Mon', style: TextStyle(fontSize: 13, color: muted)),
              Text('Wed', style: TextStyle(fontSize: 13, color: muted)),
              Text('Fri', style: TextStyle(fontSize: 13, color: muted)),
              Text('Sun', style: TextStyle(fontSize: 13, color: muted)),
            ]),
          ]),
        ),
      );
}

class _Overall extends StatelessWidget {
  const _Overall();
  @override
  Widget build(BuildContext context) {
    final v = overallScore();
    return SizedBox(
      width: double.infinity,
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Overall', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
          Text('Average across ${characters.length} characters', style: const TextStyle(fontSize: 13, color: muted)),
          const SizedBox(height: 6),
          Text('${v.round()}%', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: ink)),
          const SizedBox(height: 6),
          ProgressBar(percent: v, color: primary),
        ]),
      ),
    );
  }
}
