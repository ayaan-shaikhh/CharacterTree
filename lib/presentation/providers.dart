import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/character_repository.dart';
import '../data/repositories/completion_repository.dart';
import '../data/repositories/hierarchy_repository.dart';
import '../data/repositories/score_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final characterRepositoryProvider = Provider(
  (ref) => CharacterRepository(ref.watch(databaseProvider)),
);

final completionRepositoryProvider = Provider(
  (ref) => CompletionRepository(ref.watch(databaseProvider)),
);

final hierarchyRepositoryProvider = Provider(
  (ref) => HierarchyRepository(ref.watch(databaseProvider)),
);

final treeProvider = StreamProvider(
  (ref) => ref.watch(hierarchyRepositoryProvider).watchTree(),
);

/// Last-7-day scores by id, recalculated on every change (ENG-1).
final scoresProvider = StreamProvider(
  (ref) => ScoreRepository(ref.watch(databaseProvider)).watchScores(),
);

/// Id of the selected character, attribute or activity.
class Selection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectionProvider = NotifierProvider<Selection, String?>(Selection.new);
