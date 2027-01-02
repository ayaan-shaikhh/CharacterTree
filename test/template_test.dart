import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/db/app_database.dart';
import '../lib/data/repositories/hierarchy_repository.dart';
import '../lib/data/templates.dart';

void main() {
  test('every template creates a working character', () async {
    for (final template in characterTemplates) {
      final db = AppDatabase(NativeDatabase.memory());
      final repo = HierarchyRepository(db);
      await createFromTemplate(repo, template);
      final c = (await repo.watchTree().first).single;
      expect(c.attributes.length, 4);
      expect(c.attributes.fold(0.0, (s, a) => s + a.row.weight), 100);
      for (final a in c.attributes) {
        expect(a.activities, isNotEmpty);
        for (final x in a.activities) {
          expect(x.habits.length, 1);
        }
      }
      await db.close();
    }
  });
}
