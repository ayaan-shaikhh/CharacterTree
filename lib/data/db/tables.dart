import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/frequency_type.dart';

const uuidGen = Uuid();

/// Sync-ready columns shared by every table (RDY-1 to RDY-3).
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(() => uuidGen.v4())();
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CharacterRow')
class Characters extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  /// Share of the overall "You" score, in percent.
  RealColumn get weight => real().withDefault(const Constant(0))();
}

@DataClassName('AttributeRow')
class Attributes extends Table with SyncColumns {
  TextColumn get characterId => text().references(Characters, #id)();
  TextColumn get name => text()();
  RealColumn get weight => real()();
  IntColumn get color => integer()();
  TextColumn get icon => text()();
}

@DataClassName('ActivityRow')
class Activities extends Table with SyncColumns {
  TextColumn get attributeId => text().references(Attributes, #id)();
  TextColumn get name => text()();
  RealColumn get weight => real().withDefault(const Constant(1))();
}

@DataClassName('HabitRow')
class Habits extends Table with SyncColumns {
  TextColumn get activityId => text().references(Activities, #id)();
  TextColumn get name => text()();
  TextColumn get frequencyType => textEnum<FrequencyType>()();
  IntColumn get targetCount => integer()();
  /// Local calendar date, yyyy-MM-dd.
  TextColumn get startDate => text()();
  /// Custom weekdays as "1,3,5" (Monday = 1).
  TextColumn get weekdays => text().nullable()();
  IntColumn get intervalDays => integer().nullable()();
}

@DataClassName('HabitCompletionRow')
class HabitCompletions extends Table with SyncColumns {
  TextColumn get habitId => text().references(Habits, #id)();
  /// Local calendar date, yyyy-MM-dd.
  TextColumn get completionDate => text()();
  DateTimeColumn get completedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {habitId, completionDate},
      ];
}

@DataClassName('AppSettingRow')
class AppSettings extends Table with SyncColumns {
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}

/// A habit's schedule from [effectiveFrom] until the next version.
@DataClassName('HabitVersionRow')
class HabitVersions extends Table with SyncColumns {
  TextColumn get habitId => text().references(Habits, #id)();
  /// Local calendar date, yyyy-MM-dd.
  TextColumn get effectiveFrom => text()();
  TextColumn get frequencyType => textEnum<FrequencyType>()();
  IntColumn get targetCount => integer()();
  TextColumn get weekdays => text().nullable()();
  IntColumn get intervalDays => integer().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {habitId, effectiveFrom},
      ];
}

/// An attribute's weight from [effectiveFrom] until the next version.
@DataClassName('AttributeWeightVersionRow')
class AttributeWeightVersions extends Table with SyncColumns {
  TextColumn get attributeId => text().references(Attributes, #id)();
  /// Local calendar date, yyyy-MM-dd.
  TextColumn get effectiveFrom => text()();
  RealColumn get weight => real()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {attributeId, effectiveFrom},
      ];
}

/// A character's weight from [effectiveFrom] until the next version.
@DataClassName('CharacterWeightVersionRow')
class CharacterWeightVersions extends Table with SyncColumns {
  TextColumn get characterId => text().references(Characters, #id)();
  /// Local calendar date, yyyy-MM-dd.
  TextColumn get effectiveFrom => text()();
  RealColumn get weight => real()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {characterId, effectiveFrom},
      ];
}
