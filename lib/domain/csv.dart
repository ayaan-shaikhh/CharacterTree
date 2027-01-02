/// One CSV line, quoting values that contain commas, quotes or line breaks.
String csvLine(List<String> values) => values
    .map((v) => v.contains(RegExp('[",\r\n]'))
        ? '"${v.replaceAll('"', '""')}"'
        : v)
    .join(',');
