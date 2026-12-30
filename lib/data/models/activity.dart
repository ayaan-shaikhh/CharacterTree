import 'habit.dart';

/// A group of habits. Score = average of its habits.
class Activity {
  const Activity(this.name, this.habits);
  final String name;
  final List<Habit> habits;
  double get score => habits.fold(0.0, (s, h) => s + h.score) / habits.length;
}
