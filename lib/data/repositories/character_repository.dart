import 'package:drift/drift.dart';

import '../db/app_database.dart';

class CharacterRepository {
  CharacterRepository(this._db);
  final AppDatabase _db;

  Stream<List<CharacterRow>> watchAll() =>
      (_db.select(_db.characters)
            ..where((c) => c.deletedAt.isNull())
            ..orderBy([(c) => OrderingTerm(expression: c.createdAt)]))
          .watch();

  Future<void> create({
    required String name,
    required String icon,
    required int color,
  }) => _db
      .into(_db.characters)
      .insert(CharactersCompanion.insert(name: name, icon: icon, color: color));
}
