import 'dart:convert';
import 'dart:io';

import '../../domain/csv.dart';
import '../db/app_database.dart';

enum ExportFormat { csv, sqlite, json }

class ExportRepository {
  ExportRepository(this._db);
  final AppDatabase _db;

  /// Writes a new file into [folder] and returns its path (UTL-1).
  Future<String> export(ExportFormat format, Directory folder) async {
    final stamp = DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(RegExp('[-:]'), '')
        .replaceAll('T', '-');
    final path = '${folder.path}${Platform.pathSeparator}'
        'charactergrid-$stamp.${format.name}';
    switch (format) {
      case ExportFormat.sqlite:
        await _db.customStatement('VACUUM INTO ?', [path]);
      case ExportFormat.json:
        await File(path).writeAsString(await _json());
      case ExportFormat.csv:
        // The byte order mark lets Excel read non-English text.
        await File(path).writeAsString('\uFEFF${await _csv()}');
    }
    return path;
  }

  /// Every table, including soft-deleted rows.
  Future<String> _json() async {
    final tables = {
      'characters': await _db.select(_db.characters).get(),
      'attributes': await _db.select(_db.attributes).get(),
      'activities': await _db.select(_db.activities).get(),
      'habits': await _db.select(_db.habits).get(),
      'habit_completions': await _db.select(_db.habitCompletions).get(),
      'habit_versions': await _db.select(_db.habitVersions).get(),
      'attribute_weight_versions':
          await _db.select(_db.attributeWeightVersions).get(),
      'character_weight_versions':
          await _db.select(_db.characterWeightVersions).get(),
      'app_settings': await _db.select(_db.appSettings).get(),
    };
    return const JsonEncoder.withIndent('  ').convert({
      'schema_version': _db.schemaVersion,
      for (final e in tables.entries)
        e.key: [for (final row in e.value) (row as dynamic).toJson()],
    });
  }

  /// The completion log, one line per completed habit and date.
  Future<String> _csv() async {
    final characters = {
      for (final r in await _db.select(_db.characters).get()) r.id: r
    };
    final attributes = {
      for (final r in await _db.select(_db.attributes).get()) r.id: r
    };
    final activities = {
      for (final r in await _db.select(_db.activities).get()) r.id: r
    };
    final habits = {
      for (final r in await _db.select(_db.habits).get()) r.id: r
    };
    final completions = await (_db.select(_db.habitCompletions)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    completions.sort((a, b) => a.completionDate.compareTo(b.completionDate));

    final lines = [
      csvLine(['date', 'character', 'attribute', 'activity', 'habit']),
    ];
    for (final c in completions) {
      final habit = habits[c.habitId]!;
      final activity = activities[habit.activityId]!;
      final attribute = attributes[activity.attributeId]!;
      lines.add(csvLine([
        c.completionDate,
        characters[attribute.characterId]!.name,
        attribute.name,
        activity.name,
        habit.name,
      ]));
    }
    return lines.join('\r\n');
  }

  /// Permanently removes all data (UTL-2). The caller must confirm first.
  Future<void> reset() => _db.transaction(() async {
        // Children before parents, because of the foreign keys.
        await _db.delete(_db.habitCompletions).go();
        await _db.delete(_db.habitVersions).go();
        await _db.delete(_db.habits).go();
        await _db.delete(_db.activities).go();
        await _db.delete(_db.attributeWeightVersions).go();
        await _db.delete(_db.attributes).go();
        await _db.delete(_db.characterWeightVersions).go();
        await _db.delete(_db.characters).go();
        await _db.delete(_db.appSettings).go();
      });
}
