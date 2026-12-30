import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/character_repository.dart';
import '../data/repositories/completion_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final characterRepositoryProvider =
    Provider((ref) => CharacterRepository(ref.watch(databaseProvider)));

final completionRepositoryProvider =
    Provider((ref) => CompletionRepository(ref.watch(databaseProvider)));

final charactersProvider =
    StreamProvider((ref) => ref.watch(characterRepositoryProvider).watchAll());
