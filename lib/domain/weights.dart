/// Splits 100% equally, to 2 decimals. The parts always total exactly 100.
List<double> equalSplit(int count) {
  if (count == 0) return const [];
  final base = 10000 ~/ count, extra = 10000 % count;
  return [for (var i = 0; i < count; i++) (base + (i < extra ? 1 : 0)) / 100];
}

/// Compares in hundredths to avoid floating point errors.
bool totals100(Iterable<double> weights) =>
    weights.fold(0, (sum, w) => sum + (w * 100).round()) == 10000;
