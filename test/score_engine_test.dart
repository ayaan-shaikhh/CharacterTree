import 'package:flutter_test/flutter_test.dart';

import '../lib/domain/frequency_type.dart';
import '../lib/domain/score_engine.dart';

final today = day(2026, 12, 31);
final week = DateSpan.last7(today);

Set<DateTime> lastDays(int n) => {for (var i = 0; i < n; i++) addDays(today, -i)};

HabitData habit(FrequencyType type,
        {int target = 0,
        int done = 0,
        DateTime? start,
        Set<int> weekdays = const {},
        int? every,
        DateTime? deletedOn}) =>
    HabitData(
      startDate: start ?? day(2026, 1, 1),
      deletedOn: deletedOn,
      completions: lastDays(done),
      schedules: [
        HabitSchedule(
          effectiveFrom: start ?? day(2026, 1, 1),
          type: type,
          targetCount: target,
          weekdays: weekdays,
          intervalDays: every,
        ),
      ],
    );

void main() {
  const multi = FrequencyType.multiplePerWeek;
  const daily = FrequencyType.daily;

  final strength = ActivityData(habits: [
    habit(multi, target: 3, done: 3),
    habit(multi, target: 3, done: 2),
    habit(daily, done: 5),
  ]);

  test('worked example: Strength and Healthy Person', () {
    final score = activityScore(strength, week)!;
    expect(formatPercent(score), '79.36%');
    final healthy = weightedAverage([(score, 40), (65, 35), (70, 25)]);
    expect(formatPercent(healthy), '71.99%');
  });

  test('new daily habit ticked on day one scores 100%', () {
    expect(habitScore(habit(daily, done: 1, start: today), week), 100);
  });

  test('a zero target is left out', () {
    expect(habitScore(habit(FrequencyType.weekly, start: today), week), isNull);
    expect(activityScore(const ActivityData(habits: []), week), isNull);
  });

  test('score is capped at 100%', () {
    expect(habitScore(habit(multi, target: 3, done: 7), week), 100);
  });

  test('target grows with the date range', () {
    final span = DateSpan(addDays(today, -13), today);
    expect(habitScore(habit(multi, target: 3, done: 3), span), 50);
  });

  test('custom weekdays and intervals', () {
    // Monday, Wednesday, Friday: 3 due dates in any 7 days.
    final mwf = habit(FrequencyType.custom, weekdays: {1, 3, 5}, done: 2);
    expect(formatPercent(habitScore(mwf, week)), '66.66%');
    final every3 = habit(FrequencyType.custom, every: 3, start: addDays(today, -6), done: 3);
    expect(habitScore(every3, week), 100);
  });

  test('changing a schedule leaves earlier scores alone', () {
    final done = {for (var i = 7; i < 10; i++) addDays(today, -i)};
    final h = HabitData(
      startDate: day(2026, 1, 1),
      completions: done,
      schedules: [
        HabitSchedule(effectiveFrom: day(2026, 1, 1), type: multi, targetCount: 3),
        HabitSchedule(effectiveFrom: addDays(today, -6), type: multi, targetCount: 5),
      ],
    );
    expect(habitScore(h, DateSpan.last7(addDays(today, -7))), 100);
  });

  test('a deleted habit still counts before its deletion', () {
    final h = habit(daily, done: 7, deletedOn: addDays(today, -1));
    expect(habitScore(h, week), 100);
    expect(habitScore(h, DateSpan(today, today)), isNull);
  });

  test('weight changes are averaged by days in force', () {
    AttributeData attr(List<WeightVersion> w, int done) => AttributeData(
        weights: w,
        activities: [ActivityData(habits: [habit(daily, done: done)])]);
    final start = day(2026, 1, 1);
    final character = CharacterData([
      attr([WeightVersion(start, 50)], 7),
      attr([WeightVersion(start, 50)], 0),
    ]);
    expect(characterScore(character, week), 50);
  });

  test('trend has one point per date', () {
    final points = trend(week, (s) => activityScore(strength, s));
    expect(points.length, 7);
    expect(points.last.$1, today);
  });

  test('formatting truncates and drops trailing zeros', () {
    expect(formatPercent(75.899), '75.89%');
    expect(formatPercent(80), '80%');
    expect(formatPercent(75.8), '75.8%');
    expect(formatPercent(null), '—');
  });
}
