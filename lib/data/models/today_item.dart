import 'package:flutter/material.dart';
import 'habit.dart';

/// A habit together with where it lives, for the "Today's habits" list.
class TodayItem {
  const TodayItem(this.habit, this.path, this.color);
  final Habit habit;
  final String path;
  final Color color;
}
