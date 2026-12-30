import 'package:flutter/material.dart';

import 'models/models.dart';

/// Hard-coded sample data used by the static demo.

const userName = 'Alex';
const todayLabel = 'Sunday, 20 December';

final List<Character> characters = [
  const Character(
    name: 'The Healthy Person',
    description: 'Builds lasting physical vitality, strength, balanced nutrition and restorative recovery.',
    color: Color(0xFF10B981),
    change: 6,
    trend: [62, 68, 65, 74, 70, 76, 72],
    attributes: [
      Attribute('Strength', 40, [
        Activity('Gym', [
          Habit('Upper-body workout', completed: 1, target: 1, doneToday: true),
          Habit('Lower-body workout', completed: 1, target: 1),
          Habit('Full-body workout', completed: 1, target: 1),
        ]),
        Activity('Running', [Habit('Outdoor 5K run', completed: 2, target: 3)]),
        Activity('Stretching', [Habit('15-min mobility stretch', completed: 5, target: 7)]),
      ]),
      Attribute('Nutrition', 35, [
        Activity('Healthy Eating', [Habit('Log meals', completed: 13, target: 20)]),
      ]),
      Attribute('Recovery', 25, [
        Activity('Sleep', [Habit('8 hours of sleep', completed: 14, target: 20)]),
      ]),
    ],
  ),
  const Character(
    name: 'The Intellectual',
    description: 'Reads widely, sharpens technical skill and thinks critically.',
    color: Color(0xFF8B6FD8),
    change: 2,
    trend: [58, 60, 63, 61, 66, 65, 64],
    attributes: [
      Attribute('Reading', 40, [
        Activity('Books', [Habit('Read 30 pages', completed: 5, target: 7, doneToday: true)]),
        Activity('Articles', [Habit('Read one article', completed: 3, target: 5)]),
      ]),
      Attribute('Technical Knowledge', 60, [
        Activity('Programming', [Habit('Solve 1 coding problem', completed: 3, target: 5)]),
        Activity('System Design', [Habit('Read a design case study', completed: 1, target: 2)]),
      ]),
    ],
  ),
  const Character(
    name: 'The Disciplined Person',
    description: 'Plans the day, protects focus and keeps routines consistent.',
    color: Color(0xFFB89020),
    change: -3,
    trend: [64, 62, 60, 61, 59, 60, 58],
    attributes: [
      Attribute('Time Management', 50, [
        Activity('Daily Planning', [Habit('Plan the day', completed: 4, target: 7)]),
      ]),
      Attribute('Focus', 50, [
        Activity('Deep Work', [Habit('90-minute focus block', completed: 2, target: 5)]),
      ]),
    ],
  ),
];

List<TodayItem> todaysHabits() => [
      for (final c in characters)
        for (final a in c.attributes)
          for (final act in a.activities)
            for (final h in act.habits)
              if (_scheduledToday(h)) TodayItem(h, '${c.name} › ${a.name} › ${act.name}', c.color),
    ];

// Static demo rule: show habits that still have sessions left this week or were done today.
bool _scheduledToday(Habit h) => h.doneToday || h.completed < h.target;

double overallScore() => characters.fold(0.0, (s, c) => s + c.score) / characters.length;
