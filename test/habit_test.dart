import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/db/app_database.dart';
import '../lib/data/repositories/completion_repository.dart';
import '../lib/data/repositories/hierarchy_repository.dart';
import '../lib/domain/dates.dart';
import '../lib/domain/frequency_type.dart';

void main() {
  test('editable dates cover 7 days and respect the start date', () {
    final now = DateTime(2027, 1, 2);
    expect(editableDates(now, '2026-01-01').length, 7);
    expect(editableDates(now, '2026-01-01').last, '2026-12-27');
    expect(editableDates(now, '2027-01-01'), ['2027-01-02', '2027-01-01']);
  });

  test('habit create, edit, log and delete', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = HierarchyRepository(db);
    final log = CompletionRepository(db);
    final c = await repo.createCharacter(name: 'C', icon: 'person', color: 0);
    final a = await repo.createAttribute(c, name: 'A', icon: 'star', color: 0);
    final x = await repo.createActivity(a, name: 'X');
    final today = dateKey(DateTime.now());

    final id = await repo.createHabit(x,
        HabitInput(name: 'H', type: FrequencyType.daily, startDate: today));
    await repo.updateHabit(
        id,
        HabitInput(
            name: 'H', type: FrequencyType.weekly, startDate: today));
    final versions = await db.select(db.habitVersions).get();
    expect(versions.single.targetCount, 1);

    await log.add(id, today);
    await log.add(id, today);
    await repo.deleteHabit(id);
    final kept = await db.select(db.habitCompletions).get();
    expect(kept.single.deletedAt, isNull);
    await db.close();
  });
}
