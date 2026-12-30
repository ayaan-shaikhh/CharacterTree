import 'activity.dart';

/// A group of activities. Score = average of its activities.
class Attribute {
  const Attribute(this.name, this.weight, this.activities);
  final String name;
  final int weight; // percent, weights in a character sum to 100
  final List<Activity> activities;
  double get score => activities.fold(0.0, (s, a) => s + a.score) / activities.length;
}
