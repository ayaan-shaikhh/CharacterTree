import 'package:drift/drift.dart';

import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';
import '../../domain/weights.dart';
import '../db/app_database.dart';

class HabitNode {
  HabitNode(this.row, this.completions);
  final HabitRow row;

  /// Dates (yyyy-MM-dd) with an active completion.
  final Set<String> completions;
}

/// What the habit form collects.
class HabitInput {
  const HabitInput({
    required this.name,
    required this.type,
    required this.startDate,
    this.timesPerWeek = 3,
    this.weekdays = const {},
    this.intervalDays,
  });
  final String name, startDate;
  final FrequencyType type;
  final int timesPerWeek;
  final Set<int> weekdays;
  final int? intervalDays;

  int get targetCount => switch (type) {
    FrequencyType.daily => 7,
    FrequencyType.weekly => 1,
    FrequencyType.multiplePerWeek => timesPerWeek,
    FrequencyType.custom =>
      weekdays.isNotEmpty ? weekdays.length : (7 / intervalDays!).ceil(),
  };

  String? get weekdayText => type == FrequencyType.custom && weekdays.isNotEmpty
      ? (weekdays.toList()..sort()).join(',')
      : null;

  int? get interval =>
      type == FrequencyType.custom && weekdays.isEmpty ? intervalDays : null;
}

class ActivityNode {
  ActivityNode(this.row, this.habits);
  final ActivityRow row;
  final List<HabitNode> habits;
}

class AttributeNode {
  AttributeNode(this.row, this.activities);
  final AttributeRow row;
  final List<ActivityNode> activities;
}

class CharacterNode {
  CharacterNode(this.row, this.attributes);
  final CharacterRow row;
  final List<AttributeNode> attributes;
}

String _today() => dateKey(DateTime.now());
DateTime _now() => DateTime.now().toUtc();

class HierarchyRepository {
  HierarchyRepository(this._db);
  final AppDatabase _db;

  /// Emits the whole tree again whenever one of its tables changes.
  Stream<List<CharacterNode>> watchTree() => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.characters,
          _db.attributes,
          _db.activities,
          _db.habits,
          _db.habitCompletions,
        },
      )
      .watch()
      .asyncMap((_) => _loadTree());

  Future<List<CharacterNode>> _loadTree() async {
    final characters =
        await (_db.select(_db.characters)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    final attributes =
        await (_db.select(_db.attributes)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    final activities =
        await (_db.select(_db.activities)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    final habits =
        await (_db.select(_db.habits)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();

    final completions = await (_db.select(
      _db.habitCompletions,
    )..where((t) => t.deletedAt.isNull())).get();
    final done = <String, Set<String>>{};
    for (final x in completions) {
      (done[x.habitId] ??= {}).add(x.completionDate);
    }

    return [
      for (final c in characters)
        CharacterNode(c, [
          for (final a in attributes.where((a) => a.characterId == c.id))
            AttributeNode(a, [
              for (final x in activities.where((x) => x.attributeId == a.id))
                ActivityNode(x, [
                  for (final h in habits.where((h) => h.activityId == x.id))
                    HabitNode(h, done[h.id] ?? {}),
                ]),
            ]),
        ]),
    ];
  }

  // Characters

  Future<String> createCharacter({
    required String name,
    String description = '',
    required String icon,
    required int color,
  }) => _db.transaction(() async {
    final row = await _db
        .into(_db.characters)
        .insertReturning(
          CharactersCompanion.insert(
            name: name,
            description: Value(description),
            icon: icon,
            color: color,
          ),
        );
    await _splitCharactersEqually();
    return row.id;
  });

  /// [weights] maps character id to its percentage of the "You" score.
  Future<void> saveCharacterWeights(Map<String, double> weights) {
    if (!totals100(weights.values)) {
      throw ArgumentError('Weights must total exactly 100%');
    }
    return _db.transaction(() async {
      for (final entry in weights.entries) {
        await _setCharacterWeight(entry.key, entry.value);
      }
    });
  }

  Future<void> _splitCharactersEqually() async {
    final rows =
        await (_db.select(_db.characters)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    final parts = equalSplit(rows.length);
    for (var i = 0; i < rows.length; i++) {
      await _setCharacterWeight(rows[i].id, parts[i]);
    }
  }

  Future<void> _setCharacterWeight(String id, double weight) async {
    await (_db.update(_db.characters)..where((t) => t.id.equals(id))).write(
      CharactersCompanion(weight: Value(weight), updatedAt: Value(_now())),
    );
    await _db
        .into(_db.characterWeightVersions)
        .insert(
          CharacterWeightVersionsCompanion.insert(
            characterId: id,
            effectiveFrom: _today(),
            weight: weight,
          ),
          onConflict: DoUpdate(
            (_) => CharacterWeightVersionsCompanion(
              weight: Value(weight),
              updatedAt: Value(_now()),
            ),
            target: [
              _db.characterWeightVersions.characterId,
              _db.characterWeightVersions.effectiveFrom,
            ],
          ),
        );
  }

  Future<void> updateCharacter(
    String id, {
    required String name,
    required String description,
    required String icon,
    required int color,
  }) => (_db.update(_db.characters)..where((t) => t.id.equals(id))).write(
    CharactersCompanion(
      name: Value(name),
      description: Value(description),
      icon: Value(icon),
      color: Value(color),
      updatedAt: Value(_now()),
    ),
  );

  // Attributes

  Future<String> createAttribute(
    String characterId, {
    required String name,
    required String icon,
    required int color,
  }) => _db.transaction(() async {
    final row = await _db
        .into(_db.attributes)
        .insertReturning(
          AttributesCompanion.insert(
            characterId: characterId,
            name: name,
            weight: 0,
            icon: icon,
            color: color,
          ),
        );
    await _splitEqually(characterId);
    return row.id;
  });

  Future<void> updateAttribute(
    String id, {
    required String name,
    required String icon,
    required int color,
  }) => (_db.update(_db.attributes)..where((t) => t.id.equals(id))).write(
    AttributesCompanion(
      name: Value(name),
      icon: Value(icon),
      color: Value(color),
      updatedAt: Value(_now()),
    ),
  );

  /// [weights] maps attribute id to percentage.
  Future<void> saveWeights(Map<String, double> weights) {
    if (!totals100(weights.values)) {
      throw ArgumentError('Weights must total exactly 100%');
    }
    return _db.transaction(() async {
      for (final entry in weights.entries) {
        await _setWeight(entry.key, entry.value);
      }
    });
  }

  Future<void> _splitEqually(String characterId) async {
    final rows =
        await (_db.select(_db.attributes)
              ..where(
                (t) => t.characterId.equals(characterId) & t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    final parts = equalSplit(rows.length);
    for (var i = 0; i < rows.length; i++) {
      await _setWeight(rows[i].id, parts[i]);
    }
  }

  /// Stores the weight and a dated history entry, one per day.
  Future<void> _setWeight(String attributeId, double weight) async {
    await (_db.update(
      _db.attributes,
    )..where((t) => t.id.equals(attributeId))).write(
      AttributesCompanion(weight: Value(weight), updatedAt: Value(_now())),
    );
    await _db
        .into(_db.attributeWeightVersions)
        .insert(
          AttributeWeightVersionsCompanion.insert(
            attributeId: attributeId,
            effectiveFrom: _today(),
            weight: weight,
          ),
          onConflict: DoUpdate(
            (_) => AttributeWeightVersionsCompanion(
              weight: Value(weight),
              updatedAt: Value(_now()),
            ),
            target: [
              _db.attributeWeightVersions.attributeId,
              _db.attributeWeightVersions.effectiveFrom,
            ],
          ),
        );
  }

  // Activities

  Future<String> createActivity(
    String attributeId, {
    required String name,
  }) async {
    final row = await _db
        .into(_db.activities)
        .insertReturning(
          ActivitiesCompanion.insert(attributeId: attributeId, name: name),
        );
    return row.id;
  }

  Future<void> updateActivity(String id, {required String name}) =>
      (_db.update(_db.activities)..where((t) => t.id.equals(id))).write(
        ActivitiesCompanion(name: Value(name), updatedAt: Value(_now())),
      );

  /// Runs several changes so that they all succeed or none do.
  Future<T> transaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  // Habits

  Future<String> createHabit(String activityId, HabitInput input) =>
      _db.transaction(() async {
        final row = await _db
            .into(_db.habits)
            .insertReturning(
              HabitsCompanion.insert(
                activityId: activityId,
                name: input.name,
                frequencyType: input.type,
                targetCount: input.targetCount,
                startDate: input.startDate,
                weekdays: Value(input.weekdayText),
                intervalDays: Value(input.interval),
              ),
            );
        await _saveSchedule(row.id, input, input.startDate);
        return row.id;
      });

  /// The start date never changes, so past scores stay as they were.
  Future<void> updateHabit(String id, HabitInput input) =>
      _db.transaction(() async {
        await (_db.update(_db.habits)..where((t) => t.id.equals(id))).write(
          HabitsCompanion(
            name: Value(input.name),
            frequencyType: Value(input.type),
            targetCount: Value(input.targetCount),
            weekdays: Value(input.weekdayText),
            intervalDays: Value(input.interval),
            updatedAt: Value(_now()),
          ),
        );
        await _saveSchedule(id, input, _today());
      });

  Future<void> deleteHabit(String id) {
    final now = Value(_now());
    return (_db.update(_db.habits)..where((t) => t.id.equals(id))).write(
      HabitsCompanion(deletedAt: now, updatedAt: now),
    );
  }

  /// One schedule history entry per habit per day.
  Future<void> _saveSchedule(String habitId, HabitInput input, String from) =>
      _db
          .into(_db.habitVersions)
          .insert(
            HabitVersionsCompanion.insert(
              habitId: habitId,
              effectiveFrom: from,
              frequencyType: input.type,
              targetCount: input.targetCount,
              weekdays: Value(input.weekdayText),
              intervalDays: Value(input.interval),
            ),
            onConflict: DoUpdate(
              (_) => HabitVersionsCompanion(
                frequencyType: Value(input.type),
                targetCount: Value(input.targetCount),
                weekdays: Value(input.weekdayText),
                intervalDays: Value(input.interval),
                updatedAt: Value(_now()),
              ),
              target: [
                _db.habitVersions.habitId,
                _db.habitVersions.effectiveFrom,
              ],
            ),
          );

  // Soft deletes. Completions are kept so that past scores do not change.

  Future<void> deleteActivity(String id) => _db.transaction(() async {
    final now = Value(_now());
    await (_db.update(_db.habits)
          ..where((t) => t.activityId.equals(id) & t.deletedAt.isNull()))
        .write(HabitsCompanion(deletedAt: now, updatedAt: now));
    await (_db.update(_db.activities)..where((t) => t.id.equals(id))).write(
      ActivitiesCompanion(deletedAt: now, updatedAt: now),
    );
  });

  Future<void> deleteAttribute(String id) => _db.transaction(() async {
    final attribute = await (_db.select(
      _db.attributes,
    )..where((t) => t.id.equals(id))).getSingle();
    await _deleteAttributeTree(id);
    await _splitEqually(attribute.characterId);
  });

  Future<void> deleteCharacter(String id) => _db.transaction(() async {
    final rows = await (_db.select(
      _db.attributes,
    )..where((t) => t.characterId.equals(id) & t.deletedAt.isNull())).get();
    for (final a in rows) {
      await _deleteAttributeTree(a.id);
    }
    final now = Value(_now());
    await (_db.update(_db.characters)..where((t) => t.id.equals(id))).write(
      CharactersCompanion(deletedAt: now, updatedAt: now),
    );
    await _splitCharactersEqually();
  });

  Future<void> _deleteAttributeTree(String id) async {
    final rows = await (_db.select(
      _db.activities,
    )..where((t) => t.attributeId.equals(id) & t.deletedAt.isNull())).get();
    for (final x in rows) {
      await deleteActivity(x.id);
    }
    final now = Value(_now());
    await (_db.update(_db.attributes)..where((t) => t.id.equals(id))).write(
      AttributesCompanion(deletedAt: now, updatedAt: now),
    );
  }
}
