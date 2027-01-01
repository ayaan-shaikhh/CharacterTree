import '../../domain/score_engine.dart';
import '../db/app_database.dart';

DateTime _date(DateTime d) => day(d.year, d.month, d.day);
DateTime _parse(String key) => _date(DateTime.parse(key));
DateTime? _deleted(DateTime? at) => at == null ? null : _date(at.toLocal());
Set<int> _weekdays(String? text) => {
  for (final d in text?.split(',') ?? <String>[]) int.parse(d),
};

/// Turns database rows into score engine input. Deleted items are included,
/// so that they still count on the days before they were deleted.
class ScoreRepository {
  ScoreRepository(this._db);
  final AppDatabase _db;

  Stream<Map<String, double?>> watchScores() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.characters,
          _db.attributes,
          _db.activities,
          _db.habits,
          _db.habitCompletions,
          _db.habitVersions,
          _db.attributeWeightVersions,
          _db.characterWeightVersions,
        },
      )
      .watch()
      .asyncMap((_) => load(DateTime.now()));

  /// Last-7-day scores keyed by habit, activity, attribute and character id.
  Future<Map<String, double?>> load(DateTime now) async {
    final span = DateSpan.last7(_date(now));
    final characters = await _db.select(_db.characters).get();
    final attributes = await _db.select(_db.attributes).get();
    final activities = await _db.select(_db.activities).get();
    final habits = await _db.select(_db.habits).get();
    final completions = await (_db.select(
      _db.habitCompletions,
    )..where((t) => t.deletedAt.isNull())).get();
    final schedules = await _db.select(_db.habitVersions).get();
    final weights = await _db.select(_db.attributeWeightVersions).get();

    final done = <String, Set<DateTime>>{};
    for (final c in completions) {
      (done[c.habitId] ??= {}).add(_parse(c.completionDate));
    }

    final characterWeights = await _db
        .select(_db.characterWeightVersions)
        .get();
    final everyone = <CharacterData>[];
    final scores = <String, double?>{};

    HabitData habit(HabitRow h) {
      final versions = [
        for (final v in schedules.where((v) => v.habitId == h.id))
          HabitSchedule(
            effectiveFrom: _parse(v.effectiveFrom),
            type: v.frequencyType,
            targetCount: v.targetCount,
            weekdays: _weekdays(v.weekdays),
            intervalDays: v.intervalDays,
          ),
      ];
      final data = HabitData(
        startDate: _parse(h.startDate),
        deletedOn: _deleted(h.deletedAt),
        completions: done[h.id] ?? {},
        schedules: versions.isNotEmpty
            ? versions
            : [
                HabitSchedule(
                  effectiveFrom: _parse(h.startDate),
                  type: h.frequencyType,
                  targetCount: h.targetCount,
                  weekdays: _weekdays(h.weekdays),
                  intervalDays: h.intervalDays,
                ),
              ],
      );
      scores[h.id] = habitScore(data, span);
      return data;
    }

    ActivityData activity(ActivityRow x) {
      final data = ActivityData(
        weight: x.weight,
        habits: [
          for (final h in habits.where((h) => h.activityId == x.id)) habit(h),
        ],
      );
      scores[x.id] = activityScore(data, span);
      return data;
    }

    AttributeData attribute(AttributeRow a) {
      final history = [
        for (final w in weights.where((w) => w.attributeId == a.id))
          WeightVersion(_parse(w.effectiveFrom), w.weight),
      ];
      final data = AttributeData(
        deletedOn: _deleted(a.deletedAt),
        weights: history.isNotEmpty
            ? history
            : [WeightVersion(span.from, a.weight)],
        activities: [
          for (final x in activities.where((x) => x.attributeId == a.id))
            activity(x),
        ],
      );
      scores[a.id] = attributeScore(data, span);
      return data;
    }

    for (final c in characters) {
      final data = CharacterData(
        [
          for (final a in attributes.where((a) => a.characterId == c.id))
            attribute(a),
        ],
        deletedOn: _deleted(c.deletedAt),
        weights: [
          for (final w in characterWeights.where((w) => w.characterId == c.id))
            WeightVersion(_parse(w.effectiveFrom), w.weight),
        ],
      );
      everyone.add(data);
      scores[c.id] = characterScore(data, span);
    }
    scores['you'] = youScore(everyone, span);
    return scores;
  }
}
