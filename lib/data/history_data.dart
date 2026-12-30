import 'dart:math' as math;

import '../core/utils/date_utils.dart';
import 'sample_data.dart';

/// How many calendar months the progress heatmap covers (including the current one).
const historyMonths = 20;

final DateTime historyEnd = dateOnly(DateTime.now());
final DateTime historyStart = DateTime(historyEnd.year, historyEnd.month - (historyMonths - 1), 1);

final Map<int, Map<DateTime, double>> _cache = {};

/// Daily score (0-100) for every day from [historyStart] to [historyEnd].
/// Pass a character index for one character, or null for the average of all.
/// Demo data: deterministic, improves over time, and the current week mirrors each character's 7-day trend.
Map<DateTime, double> dailyScores([int? characterIndex]) => _cache.putIfAbsent(
      characterIndex ?? -1,
      () => characterIndex == null ? _combined() : _generate(characterIndex),
    );

Map<DateTime, double> _generate(int index) {
  final rng = math.Random(31 * (index + 1));
  final total = daysBetween(historyStart, historyEnd);
  final out = <DateTime, double>{};
  for (var i = 0; i <= total; i++) {
    final progress = i / total;
    final skipChance = 0.40 - 0.28 * progress;
    var v = 0.0;
    if (rng.nextDouble() > skipChance) {
      v = 25 + 40 * progress + rng.nextDouble() * 35;
    }
    out[addDays(historyStart, i)] = v.clamp(0.0, 100.0).toDouble();
  }
  // Current week (Mon..today) mirrors the character's trend values.
  final trend = characters[index].trend;
  for (var w = 0; w < historyEnd.weekday; w++) {
    out[addDays(historyEnd, -(historyEnd.weekday - 1 - w))] = trend[w].toDouble();
  }
  return out;
}

Map<DateTime, double> _combined() {
  final all = [for (var i = 0; i < characters.length; i++) dailyScores(i)];
  final out = <DateTime, double>{};
  for (final d in all.first.keys) {
    out[d] = all.fold(0.0, (s, m) => s + (m[d] ?? 0)) / all.length;
  }
  return out;
}
