import 'dates.dart';
import 'frequency_type.dart';

/// Whether a habit still needs doing on [now].
///
/// Weekday and every-N-days habits are due only on their scheduled dates.
/// Weekly habits stay due until the target is met in the previous 6 days.
bool isDue({
  required DateTime now,
  required FrequencyType type,
  required int targetCount,
  required String startDate,
  String? weekdays,
  int? intervalDays,
  required Set<String> completions,
}) {
  final today = dateKey(now);
  if (startDate.compareTo(today) > 0) return false;
  switch (type) {
    case FrequencyType.daily:
      return true;
    case FrequencyType.weekly:
    case FrequencyType.multiplePerWeek:
      final done = editableDates(now, startDate)
          .where((d) => d != today && completions.contains(d))
          .length;
      return done < targetCount;
    case FrequencyType.custom:
      if (weekdays != null) {
        return weekdays.split(',').contains('${now.weekday}');
      }
      final start = DateTime.parse(startDate);
      final days = DateTime.utc(now.year, now.month, now.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
      return days % intervalDays! == 0;
  }
}
