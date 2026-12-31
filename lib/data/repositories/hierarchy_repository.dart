import 'package:drift/drift.dart';

import '../../domain/weights.dart';
import '../db/app_database.dart';

class ActivityNode {
  ActivityNode(this.row, this.habits);
  final ActivityRow row;
  final List<HabitRow> habits;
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

String _today() => DateTime.now().toIso8601String().substring(0, 10);
DateTime _now() => DateTime.now().toUtc();

class HierarchyRepository {
  HierarchyRepository(this._db);
  final AppDatabase _db;

  /// Emits the whole tree again whenever one of its tables changes.
  Stream<List<CharacterNode>> watchTree() => _db
      .customSelect('SELECT 1', readsFrom: {
        _db.characters,
        _db.attributes,
        _db.activities,
        _db.habits,
      })
      .watch()
      .asyncMap((_) => _loadTree());

  Future<List<CharacterNode>> _loadTree() async {
    final characters = await (_db.select(_db.characters)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final attributes = await (_db.select(_db.attributes)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final activities = await (_db.select(_db.activities)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final habits = await (_db.select(_db.habits)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();

    return [
      for (final c in characters)
        CharacterNode(c, [
          for (final a in attributes.where((a) => a.characterId == c.id))
            AttributeNode(a, [
              for (final x in activities.where((x) => x.attributeId == a.id))
                ActivityNode(x, habits.where((h) => h.activityId == x.id).toList()),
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
  }) async {
    final row = await _db.into(_db.characters).insertReturning(
          CharactersCompanion.insert(
            name: name,
            description: Value(description),
            icon: icon,
            color: color,
          ),
        );
    return row.id;
  }

  Future<void> updateCharacter(String id,
          {required String name,
          required String description,
          required String icon,
          required int color}) =>
      (_db.update(_db.characters)..where((t) => t.id.equals(id))).write(
        CharactersCompanion(
          name: Value(name),
          description: Value(description),
          icon: Value(icon),
          color: Value(color),
          updatedAt: Value(_now()),
        ),
      );

  // Attributes

  Future<String> createAttribute(String characterId,
          {required String name, required String icon, required int color}) =>
      _db.transaction(() async {
        final row = await _db.into(_db.attributes).insertReturning(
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

  Future<void> updateAttribute(String id,
          {required String name, required String icon, required int color}) =>
      (_db.update(_db.attributes)..where((t) => t.id.equals(id))).write(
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
    final rows = await (_db.select(_db.attributes)
          ..where((t) => t.characterId.equals(characterId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final parts = equalSplit(rows.length);
    for (var i = 0; i < rows.length; i++) {
      await _setWeight(rows[i].id, parts[i]);
    }
  }

  /// Stores the weight and a dated history entry, one per day.
  Future<void> _setWeight(String attributeId, double weight) async {
    await (_db.update(_db.attributes)..where((t) => t.id.equals(attributeId)))
        .write(AttributesCompanion(weight: Value(weight), updatedAt: Value(_now())));
    await _db.into(_db.attributeWeightVersions).insert(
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

  Future<String> createActivity(String attributeId, {required String name}) async {
    final row = await _db.into(_db.activities).insertReturning(
          ActivitiesCompanion.insert(attributeId: attributeId, name: name),
        );
    return row.id;
  }

  Future<void> updateActivity(String id, {required String name}) =>
      (_db.update(_db.activities)..where((t) => t.id.equals(id)))
          .write(ActivitiesCompanion(name: Value(name), updatedAt: Value(_now())));

  // Soft deletes. Completions are kept so that past scores do not change.

  Future<void> deleteActivity(String id) => _db.transaction(() async {
        final now = Value(_now());
        await (_db.update(_db.habits)
              ..where((t) => t.activityId.equals(id) & t.deletedAt.isNull()))
            .write(HabitsCompanion(deletedAt: now, updatedAt: now));
        await (_db.update(_db.activities)..where((t) => t.id.equals(id)))
            .write(ActivitiesCompanion(deletedAt: now, updatedAt: now));
      });

  Future<void> deleteAttribute(String id) => _db.transaction(() async {
        final attribute = await (_db.select(_db.attributes)
              ..where((t) => t.id.equals(id)))
            .getSingle();
        await _deleteAttributeTree(id);
        await _splitEqually(attribute.characterId);
      });

  Future<void> deleteCharacter(String id) => _db.transaction(() async {
        final rows = await (_db.select(_db.attributes)
              ..where((t) => t.characterId.equals(id) & t.deletedAt.isNull()))
            .get();
        for (final a in rows) {
          await _deleteAttributeTree(a.id);
        }
        final now = Value(_now());
        await (_db.update(_db.characters)..where((t) => t.id.equals(id)))
            .write(CharactersCompanion(deletedAt: now, updatedAt: now));
      });

  Future<void> _deleteAttributeTree(String id) async {
    final rows = await (_db.select(_db.activities)
          ..where((t) => t.attributeId.equals(id) & t.deletedAt.isNull()))
        .get();
    for (final x in rows) {
      await deleteActivity(x.id);
    }
    final now = Value(_now());
    await (_db.update(_db.attributes)..where((t) => t.id.equals(id)))
        .write(AttributesCompanion(deletedAt: now, updatedAt: now));
  }
}
