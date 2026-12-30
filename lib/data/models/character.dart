import 'package:flutter/material.dart';
import 'attribute.dart';

/// Top-level persona. Score = weighted sum of its attributes.
class Character {
  const Character({
    required this.name,
    required this.description,
    required this.color,
    required this.attributes,
    required this.trend,
    required this.change,
  });
  final String name, description;
  final Color color;
  final List<Attribute> attributes;
  final List<int> trend; // last 7 days, Mon..Sun
  final int change; // points vs. last week
  double get score => attributes.fold(0.0, (s, a) => s + a.score * a.weight / 100);
}
