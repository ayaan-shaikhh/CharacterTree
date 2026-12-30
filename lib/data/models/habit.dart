/// A single trackable habit. Score = completed / target, capped at 100%.
class Habit {
  const Habit(this.name, {required this.completed, required this.target, this.doneToday = false});
  final String name;
  final int completed, target;
  final bool doneToday;
  double get score => (completed / target).clamp(0.0, 1.0) * 100;
}
