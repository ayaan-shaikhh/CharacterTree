import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// [date] is always a local calendar date, yyyy-MM-dd.
class CompletionRepository {
  CompletionRepository(this._db);
  final AppDatabase _db;

  /// Adds a completion, restoring a soft-deleted row if one exists (RDY-5).
  Future<void> add(String habitId, String date) {
    final now = DateTime.now().toUtc();
    return _db
        .into(_db.habitCompletions)
        .insert(
          HabitCompletionsCompanion.insert(
            habitId: habitId,
            completionDate: date,
            completedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => HabitCompletionsCompanion(
              deletedAt: const Value(null),
              completedAt: Value(now),
              updatedAt: Value(now),
            ),
            target: [
              _db.habitCompletions.habitId,
              _db.habitCompletions.completionDate,
            ],
          ),
        );
  }

  Future<void> remove(String habitId, String date) {
    final now = DateTime.now().toUtc();
    return (_db.update(_db.habitCompletions)..where(
          (c) => c.habitId.equals(habitId) & c.completionDate.equals(date),
        ))
        .write(
          HabitCompletionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }
}
