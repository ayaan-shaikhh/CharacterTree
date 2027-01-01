import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/character_repository.dart';
import '../data/repositories/completion_repository.dart';
import '../data/repositories/hierarchy_repository.dart';
import '../data/repositories/score_repository.dart';
import '../domain/score_engine.dart';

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

/// The chosen From and To dates; null means the last 7 days.
class DateRange extends Notifier<DateSpan?> {
  @override
  DateSpan? build() => null; // not saved: the app opens on the default

  void select(DateSpan? span) => state = span;
}

final dateRangeProvider = NotifierProvider<DateRange, DateSpan?>(DateRange.new);

/// Scores by id for the chosen range, recalculated on every change (ENG-1).
final scoresProvider = StreamProvider((ref) =>
    ScoreRepository(ref.watch(databaseProvider))
        .watchScores(ref.watch(dateRangeProvider)));

final trendProvider = StreamProvider((ref) =>
    ScoreRepository(ref.watch(databaseProvider))
        .watchTrend(ref.watch(dateRangeProvider)));

/// Id of the selected character, attribute or activity.
class Selection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectionProvider = NotifierProvider<Selection, String?>(Selection.new);
