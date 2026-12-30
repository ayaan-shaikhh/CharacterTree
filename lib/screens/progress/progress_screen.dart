import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../data/history_data.dart';
import '../../data/sample_data.dart';
import '../../widgets/widgets.dart';

const _allColor = primary;

/// Progress tab: calendar heatmap of daily scores, filterable per character.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _filter = -1; // -1 = all characters, otherwise a character index
  DateTime? _hover;

  @override
  Widget build(BuildContext context) {
    final scores = dailyScores(_filter == -1 ? null : _filter);
    final color = _filter == -1 ? _allColor : characters[_filter].color;
    final scope = _filter == -1 ? 'all characters' : characters[_filter].name;
    final month = _hover ?? historyEnd;
    final m = _MonthStats.of(scores, month);

    return Column(children: [
      const TopBar(
        title: 'Progress',
        actions: [Text(todayLabel, style: TextStyle(fontSize: 13, color: muted))],
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              _FilterChip(label: 'All characters', selected: _filter == -1, onTap: () => setState(() => _filter = -1)),
              for (var i = 0; i < characters.length; i++)
                _FilterChip(
                  label: characters[i].name.replaceFirst('The ', ''),
                  dot: characters[i].color,
                  selected: _filter == i,
                  onTap: () => setState(() => _filter = i),
                ),
            ]),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Daily activity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink)),
                      const SizedBox(height: 2),
                      Text('Daily score for $scope', style: const TextStyle(fontSize: 13, color: muted)),
                    ]),
                    _Legend(color: color),
                  ]),
                  const SizedBox(height: 16),
                  ActivityHeatmap(
                    scores: scores,
                    start: historyStart,
                    today: historyEnd,
                    color: color,
                    onHover: (d) => setState(() => _hover = d),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.only(top: 14),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: line))),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Flexible(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(
                            text: '${monthNames[month.month - 1]} ${month.year}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ink),
                          ),
                          TextSpan(
                            text: '   ${m.active} active days · avg ${m.avg.round()}% · best ${m.best.round()}%',
                            style: const TextStyle(fontSize: 13, color: muted),
                          ),
                        ])),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        _hover == null ? 'Hover over a day for details' : _dayText(scores, _hover!),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _hover == null ? FontWeight.w400 : FontWeight.w600,
                          color: _hover == null ? muted : ink,
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            _StatsRow(scores: scores),
          ]),
        ),
      ),
    ]);
  }

  static String _dayText(Map<DateTime, double> scores, DateTime d) {
    final s = scores[d] ?? 0;
    return '${formatDay(d)} · ${s <= 0 ? 'no activity' : '${s.round()}%'}';
  }
}

/// Totals for one calendar month (up to today).
class _MonthStats {
  _MonthStats(this.active, this.avg, this.best);
  final int active;
  final double avg, best;

  factory _MonthStats.of(Map<DateTime, double> scores, DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final end = last.isAfter(historyEnd) ? historyEnd : last;
    final days = daysBetween(first, end) + 1;
    var active = 0;
    var sum = 0.0;
    var best = 0.0;
    for (var i = 0; i < days; i++) {
      final s = scores[addDays(first, i)] ?? 0;
      if (s > 0) active++;
      sum += s;
      if (s > best) best = s;
    }
    return _MonthStats(active, days > 0 ? sum / days : 0, best);
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.scores});
  final Map<DateTime, double> scores;

  @override
  Widget build(BuildContext context) {
    final total = daysBetween(historyStart, historyEnd) + 1;
    var active = 0;
    var sum = 0.0;
    var longest = 0, run = 0;
    for (var i = 0; i < total; i++) {
      final s = scores[addDays(historyStart, i)] ?? 0;
      sum += s;
      if (s > 0) {
        active++;
        run++;
        if (run > longest) longest = run;
      } else {
        run = 0;
      }
    }
    // Current streak: consecutive active days up to today (today may still be pending).
    var d = historyEnd;
    if ((scores[d] ?? 0) <= 0) d = addDays(d, -1);
    var streak = 0;
    while ((scores[d] ?? 0) > 0) {
      streak++;
      d = addDays(d, -1);
    }

    final items = [
      ['Current streak', '$streak', 'days in a row'],
      ['Longest streak', '$longest', 'days in a row'],
      ['Active days', '$active', 'of $total days'],
      ['Average score', '${(sum / total).round()}%', 'across all days'],
    ];
    return Row(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(width: 16),
        Expanded(
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(items[i][0], style: const TextStyle(fontSize: 13, color: muted)),
              const SizedBox(height: 8),
              Text(items[i][1], style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: ink)),
              const SizedBox(height: 2),
              Text(items[i][2], style: const TextStyle(fontSize: 12, color: muted)),
            ]),
          ),
        ),
      ],
    ]);
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Row(children: [
        const Text('Less', style: TextStyle(fontSize: 12, color: muted)),
        const SizedBox(width: 6),
        for (final s in const [0.0, 10.0, 40.0, 60.0, 90.0])
          Container(
            width: 13,
            height: 13,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(color: heatColor(color, s), borderRadius: BorderRadius.circular(3)),
          ),
        const SizedBox(width: 6),
        const Text('More', style: TextStyle(fontSize: 12, color: muted)),
      ]);
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap, this.dot});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? primary : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: selected ? ink : line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (dot != null) ...[
                Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                const SizedBox(width: 8),
              ],
              Text(label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? Colors.white : ink)),
            ]),
          ),
        ),
      );
}
