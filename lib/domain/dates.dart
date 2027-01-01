/// Local calendar date as yyyy-MM-dd, the format stored in the database.
String dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Today and the previous 6 days, newest first, not before [startDate] (HAB-5).
List<String> editableDates(DateTime now, String startDate) => [
      for (var i = 0; i < 7; i++) dateKey(DateTime(now.year, now.month, now.day - i)),
    ].where((d) => d.compareTo(startDate) >= 0).toList();
