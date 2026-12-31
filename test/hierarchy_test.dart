import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/db/app_database.dart';
import '../lib/data/repositories/hierarchy_repository.dart';

void main() {
  late AppDatabase db;
  late HierarchyRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HierarchyRepository(db);
  });
  tearDown(() => db.close());

  test('weights split to 100 and deleting cascades softly', () async {
    final c = await repo.createCharacter(name: 'C', icon: 'person', color: 0);
    final ids = [
      for (final n in ['A', 'B', 'D'])
        await repo.createAttribute(c, name: n, icon: 'star', color: 0),
    ];
    var rows = await db.select(db.attributes).get();
    expect(rows.fold(0, (s, a) => s + (a.weight * 100).round()), 10000);

    await repo.createActivity(ids.first, name: 'X');
    await repo.deleteAttribute(ids.first);
    rows = await db.select(db.attributes).get();
    expect(rows.where((a) => a.deletedAt == null).map((a) => a.weight), [50, 50]);
    expect((await db.select(db.activities).get()).single.deletedAt, isNotNull);

    await repo.deleteCharacter(c);
    expect((await repo.watchTree().first), isEmpty);
  });

  test('weights that do not total 100 are refused', () {
    expect(() => repo.saveWeights({'a': 60, 'b': 30}), throwsArgumentError);
  });
}
