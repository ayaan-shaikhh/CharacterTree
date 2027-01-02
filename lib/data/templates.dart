import '../domain/dates.dart';
import '../domain/frequency_type.dart';
import 'repositories/hierarchy_repository.dart';

/// [times] is per week; [days] (Monday = 1) makes a weekday habit.
class TemplateHabit {
  const TemplateHabit(this.activity, this.name,
      {this.times = 7, this.days = const {}});
  final String activity, name;
  final int times;
  final Set<int> days;

  FrequencyType get type => days.isNotEmpty
      ? FrequencyType.custom
      : switch (times) {
          7 => FrequencyType.daily,
          1 => FrequencyType.weekly,
          _ => FrequencyType.multiplePerWeek,
        };
}

class CharacterTemplate {
  const CharacterTemplate(
      this.name, this.description, this.icon, this.color, this.attributes);
  final String name, description, icon;
  final int color;

  /// Attribute name to its activities, one habit each. Weights start equal.
  final Map<String, List<TemplateHabit>> attributes;
}

const _weekdays = {1, 2, 3, 4, 5};

const characterTemplates = [
  CharacterTemplate(
      'The Healthy Person', 'A strong, rested and balanced body and mind.',
      'fitness', 0xFF10B981, {
    'Strength': [
      TemplateHabit('Gym', 'Gym workout', times: 3),
      TemplateHabit('Running', 'Run for 20 minutes', times: 3),
      TemplateHabit('Stretching', 'Stretch for 10 minutes', times: 5),
    ],
    'Nutrition': [
      TemplateHabit('Healthy Eating', 'Eat a balanced plate'),
      TemplateHabit('Hydration', 'Meet your water goal'),
      TemplateHabit('Meal Planning', 'Plan the week’s meals', times: 1),
    ],
    'Recovery': [
      TemplateHabit('Sleep', 'Sleep 7 to 9 hours'),
      TemplateHabit('Rest Days', 'Take a rest day', times: 1),
      TemplateHabit('Mobility', 'Mobility routine', times: 3),
    ],
    'Mental Wellness': [
      TemplateHabit('Meditation', 'Meditate for 10 minutes'),
      TemplateHabit('Journaling', 'Write a journal entry', times: 4),
    ],
  }),
  CharacterTemplate('The Intellectual', 'Curious, informed and clear-thinking.',
      'book', 0xFF6366F1, {
    'Reading': [
      TemplateHabit('Books', 'Read 20 pages'),
      TemplateHabit('Articles', 'Read one good article', times: 5),
      TemplateHabit('Research Papers', 'Read a research paper', times: 1),
    ],
    'Technical Knowledge': [
      TemplateHabit('Programming', 'Code for 30 minutes', times: 5),
      TemplateHabit('System Design', 'Study one design topic', times: 2),
    ],
    'General Knowledge': [
      TemplateHabit('Current Affairs', 'Catch up on the news', times: 5),
      TemplateHabit('History', 'Learn about a historical event', times: 2),
      TemplateHabit('Science', 'Learn a science concept', times: 2),
    ],
    'Critical Thinking': [
      TemplateHabit('Problem Solving', 'Solve a hard problem', times: 3),
    ],
  }),
  CharacterTemplate('The Disciplined Person',
      'Plans well, focuses deeply and follows through.', 'star', 0xFFF59E0B, {
    'Time Management': [
      TemplateHabit('Daily Planning', 'Plan the day'),
      TemplateHabit('Time Blocking', 'Block time for key tasks',
          days: _weekdays),
    ],
    'Consistency': [
      TemplateHabit('Morning Routine', 'Complete the morning routine'),
    ],
    'Focus': [
      TemplateHabit('Deep Work', 'One hour of deep work', days: _weekdays),
      TemplateHabit('Distraction Management', 'No phone during focus time',
          times: 5),
    ],
    'Responsibility': [
      TemplateHabit('Evening Routine', 'Review the day and tidy up'),
    ],
  }),
  CharacterTemplate('The Confident Person',
      'Speaks clearly and is at ease with people.', 'talk', 0xFFF43F5E, {
    'Communication': [
      TemplateHabit('Vocabulary Development', 'Learn three new words',
          times: 5),
    ],
    'Social Skills': [
      TemplateHabit('Daily Conversations', 'Start a conversation'),
    ],
    'Public Speaking': [
      TemplateHabit('Presentation Practice', 'Rehearse a short talk', times: 1),
    ],
    'Self-Confidence': [
      TemplateHabit('Practice Speaking', 'Speak aloud for 5 minutes', times: 4),
    ],
  }),
];

/// Builds an editable character from [t], with habits starting today (CHR-2).
Future<String> createFromTemplate(
        HierarchyRepository repo, CharacterTemplate t) =>
    repo.transaction(() async {
      final character = await repo.createCharacter(
          name: t.name,
          description: t.description,
          icon: t.icon,
          color: t.color);
      final today = dateKey(DateTime.now());
      for (final entry in t.attributes.entries) {
        final attribute = await repo.createAttribute(character,
            name: entry.key, icon: t.icon, color: t.color);
        for (final h in entry.value) {
          final activity =
              await repo.createActivity(attribute, name: h.activity);
          await repo.createHabit(
            activity,
            HabitInput(
              name: h.name,
              type: h.type,
              startDate: today,
              timesPerWeek: h.times,
              weekdays: h.days,
            ),
          );
        }
      }
      return character;
    });
