import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';
import '../../domain/weights.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Characters,
    Attributes,
    Activities,
    Habits,
    HabitCompletions,
    AppSettings,
    HabitVersions,
    AttributeWeightVersions,
    CharacterWeightVersions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'character_building'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(habitVersions);
            await m.createTable(attributeWeightVersions);
          }
          if (from < 3) {
            await m.addColumn(characters, characters.weight);
            await m.createTable(characterWeightVersions);
            await _giveEqualWeights();
          }
        },
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );

  /// Characters created before schema 3 start with equal weights.
  Future<void> _giveEqualWeights() async {
    final rows = await (select(characters)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
    final parts = equalSplit(rows.length);
    for (var i = 0; i < rows.length; i++) {
      await (update(characters)..where((t) => t.id.equals(rows[i].id)))
          .write(CharactersCompanion(weight: Value(parts[i])));
      await into(characterWeightVersions).insert(
        CharacterWeightVersionsCompanion.insert(
          characterId: rows[i].id,
          effectiveFrom: dateKey(DateTime.now()),
          weight: parts[i],
        ),
      );
    }
  }
}
