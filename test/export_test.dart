import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/data/db/app_database.dart';
import '../lib/data/repositories/export_repository.dart';
import '../lib/data/repositories/hierarchy_repository.dart';
import '../lib/data/templates.dart';
import '../lib/domain/csv.dart';

void main() {
  test('CSV values are escaped', () {
    expect(csvLine(['a', 'b,c', 'say "hi"']), 'a,"b,c","say ""hi"""');
  });

  test('all three exports are written and reset empties the database',
      () async {
    final folder = Directory.systemTemp.createTempSync('cg_export');
    final db = AppDatabase(NativeDatabase.memory());
    await createFromTemplate(HierarchyRepository(db), characterTemplates.first);
    final export = ExportRepository(db);
    for (final format in ExportFormat.values) {
      final path = await export.export(format, folder);
      expect(File(path).lengthSync(), greaterThan(0));
    }
    await export.reset();
    expect(await db.select(db.characters).get(), isEmpty);
    expect(await db.select(db.habits).get(), isEmpty);
    await db.close();
    folder.deleteSync(recursive: true);
  });
}
