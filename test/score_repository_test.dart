import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/db/app_database.dart';
import '../lib/data/repositories/completion_repository.dart';
import '../lib/data/repositories/hierarchy_repository.dart';
import '../lib/data/repositories/score_repository.dart';
import '../lib/domain/dates.dart';
import '../lib/domain/frequency_type.dart';
import '../lib/domain/score_engine.dart';

void main() {
  test('one tick rolls up to every level', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = HierarchyRepository(db);
    final c = await repo.createCharacter(name: 'C', icon: 'person', color: 0);
    final a = await repo.createAttribute(c, name: 'A', icon: 'star', color: 0);
    final x = await repo.createActivity(a, name: 'X');
    final today = dateKey(DateTime.now());
    final h = await repo.createHabit(x,
        HabitInput(name: 'H', type: FrequencyType.daily, startDate: today));

    var scores = await ScoreRepository(db).load(DateTime.now());
    expect(scores[c], 0);

    await CompletionRepository(db).add(h, today);
    scores = await ScoreRepository(db).load(DateTime.now());
    for (final id in [h, x, a, c]) {
      expect(scores[id], 100);
    }
    await db.close();
  });

  test('a past range before the habit existed has no score', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = HierarchyRepository(db);
    final c = await repo.createCharacter(name: 'C', icon: 'person', color: 0);
    final now = DateTime.now();
    final past = DateSpan(day(now.year, now.month, now.day - 20),
        day(now.year, now.month, now.day - 14));
    final scores = await ScoreRepository(db).load(now, span: past);
    expect(scores[c], isNull);
    await db.close();
  });

  test('You combines characters, equal by default', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = HierarchyRepository(db);
    final today = dateKey(DateTime.now());
    final habits = <String>[];
    for (final name in ['One', 'Two']) {
      final c =
          await repo.createCharacter(name: name, icon: 'person', color: 0);
      final a = await repo.createAttribute(c, name: 'A', icon: 'star', color: 0);
      final x = await repo.createActivity(a, name: 'X');
      habits.add(await repo.createHabit(x,
          HabitInput(name: 'H', type: FrequencyType.daily, startDate: today)));
    }
    await CompletionRepository(db).add(habits.first, today);
    var scores = await ScoreRepository(db).load(DateTime.now());
    expect(scores['you'], 50);
    await db.close();
  });
}
