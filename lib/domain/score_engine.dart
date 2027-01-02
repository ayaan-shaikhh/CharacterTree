/// Pure Dart score engine (ENG-6). No Flutter or database imports.
///
/// All dates are calendar dates made with [day]. Scores run from 0 to 100;
/// null means there is nothing to score.
library;

import 'frequency_type.dart';

DateTime day(int y, int m, int d) => DateTime.utc(y, m, d);

DateTime addDays(DateTime date, int n) =>
    day(date.year, date.month, date.day + n);

class DateSpan {
  DateSpan(this.from, this.to) : assert(!to.isBefore(from));

  /// The default range: today and the previous 6 days.
  DateSpan.last7(DateTime today) : this(addDays(today, -6), today);

  final DateTime from, to;

  Iterable<DateTime> get days sync* {
    for (var d = from; !d.isAfter(to); d = addDays(d, 1)) {
      yield d;
    }
  }
}

class HabitSchedule {
  const HabitSchedule({
    required this.effectiveFrom,
    required this.type,
    this.targetCount = 0,
    this.weekdays = const {},
    this.intervalDays,
  });

  final DateTime effectiveFrom;
  final FrequencyType type;

  /// Used by multiplePerWeek only.
  final int targetCount;
  final Set<int> weekdays;
  final int? intervalDays;
}

class HabitData {
  HabitData({
    required this.startDate,
    required this.schedules,
    this.completions = const {},
    this.deletedOn,
  }) : assert(schedules.isNotEmpty);

  final DateTime startDate;
  final DateTime? deletedOn;
  final List<HabitSchedule> schedules;
  final Set<DateTime> completions;
}

class ActivityData {
  const ActivityData({required this.habits, this.weight = 1});
  final List<HabitData> habits;
  final double weight;
}

class WeightVersion {
  const WeightVersion(this.effectiveFrom, this.weight);
  final DateTime effectiveFrom;
  final double weight;
}

class AttributeData {
  AttributeData({
    required this.weights,
    required this.activities,
    this.deletedOn,
  }) : assert(weights.isNotEmpty);
  final DateTime? deletedOn;
  final List<WeightVersion> weights;
  final List<ActivityData> activities;
}

class CharacterData {
  const CharacterData(
    this.attributes, {
    this.weights = const [],
    this.deletedOn,
  });
  final List<AttributeData> attributes;
  final List<WeightVersion> weights;
  final DateTime? deletedOn;
}

/// The latest entry dated on or before [date], or the earliest if none is.
T _inForce<T>(List<T> items, DateTime Function(T) from, DateTime date) {
  final sorted = [...items]..sort((a, b) => from(a).compareTo(from(b)));
  return sorted.lastWhere(
    (i) => !from(i).isAfter(date),
    orElse: () => sorted.first,
  );
}

double? habitScore(HabitData habit, DateSpan span) {
  final (:done, :target) = habitCount(habit, span);
  if (target == 0) return null;
  return done >= target ? 100 : done * 100 / target;
}

/// Completions and target of a habit within [span].
({int done, int target}) habitCount(HabitData habit, DateSpan span) {
  var weeklySum = 0; // sum of the weekly target in force on each day
  var dueDates = 0; // custom schedules
  var done = 0;
  for (final d in span.days) {
    if (d.isBefore(habit.startDate)) continue;
    // Assumption: a deleted habit still counts up to the day before deletion.
    if (habit.deletedOn != null && !d.isBefore(habit.deletedOn!)) continue;
    final s = _inForce(habit.schedules, (s) => s.effectiveFrom, d);
    switch (s.type) {
      case FrequencyType.daily:
        weeklySum += 7;
      case FrequencyType.weekly:
        weeklySum += 1;
      case FrequencyType.multiplePerWeek:
        weeklySum += s.targetCount;
      case FrequencyType.custom:
        final due = s.weekdays.isNotEmpty
            ? s.weekdays.contains(d.weekday)
            : d.difference(habit.startDate).inDays % s.intervalDays! == 0;
        if (due) dueDates++;
    }
    if (habit.completions.contains(d)) done++;
  }
  return (done: done, target: weeklySum ~/ 7 + dueDates);
}

/// Weighted average that ignores null scores and re-balances the weights.
double? weightedAverage(Iterable<(double? score, double weight)> parts) {
  var sum = 0.0, total = 0.0;
  for (final (score, weight) in parts) {
    if (score == null || weight <= 0) continue;
    sum += score * weight;
    total += weight;
  }
  return total == 0 ? null : sum / total;
}

double? activityScore(ActivityData activity, DateSpan span) =>
    weightedAverage(activity.habits.map((h) => (habitScore(h, span), 1.0)));

double? attributeScore(AttributeData attribute, DateSpan span) =>
    weightedAverage(
      attribute.activities.map((a) => (activityScore(a, span), a.weight)),
    );

/// Weight averaged over the days of [span]; it is 0 once deleted.
double _weightOver(
  List<WeightVersion> weights,
  DateTime? deletedOn,
  DateSpan span,
) {
  var sum = 0.0, count = 0;
  for (final d in span.days) {
    count++;
    if (deletedOn != null && !d.isBefore(deletedOn)) continue;
    sum += _inForce(weights, (w) => w.effectiveFrom, d).weight;
  }
  return sum / count;
}

double? characterScore(CharacterData character, DateSpan span) =>
    weightedAverage(
      character.attributes.map(
        (a) => (
          attributeScore(a, span),
          _weightOver(a.weights, a.deletedOn, span),
        ),
      ),
    );

/// Level 0: the overall score across characters.
double? youScore(Iterable<CharacterData> characters, DateSpan span) =>
    weightedAverage(
      characters.map(
        (c) => (
          characterScore(c, span),
          c.weights.isEmpty ? 0.0 : _weightOver(c.weights, c.deletedOn, span),
        ),
      ),
    );

/// One point per date: the score for the 7 days ending on that date (ENG-5).
List<(DateTime date, double? score)> trend(
  DateSpan span,
  double? Function(DateSpan) score,
) => [for (final d in span.days) (d, score(DateSpan.last7(d)))];

/// At most 2 decimals, truncated, without trailing zeros (ENG-7).
String formatPercent(double? score) {
  if (score == null) return '—';
  // The small offset stops values such as 79.36 being read as 79.35999…
  final hundredths = (score * 100 + 1e-7).floor();
  var text = (hundredths / 100).toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return '$text%';
}
