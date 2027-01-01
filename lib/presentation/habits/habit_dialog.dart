import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/hierarchy_repository.dart';
import '../../domain/dates.dart';
import '../../domain/frequency_type.dart';

const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

Future<HabitInput?> showHabitDialog(BuildContext context, {HabitNode? habit}) =>
    showDialog<HabitInput>(
      context: context,
      builder: (_) => _HabitDialog(habit),
    );

class _HabitDialog extends StatefulWidget {
  const _HabitDialog(this.habit);
  final HabitNode? habit;

  @override
  State<_HabitDialog> createState() => _HabitDialogState();
}

class _HabitDialogState extends State<_HabitDialog> {
  late final _row = widget.habit?.row;
  late final _name = TextEditingController(text: _row?.name);
  late final _every = TextEditingController(text: '${_row?.intervalDays ?? 3}');
  late FrequencyType _type = _row?.frequencyType ?? FrequencyType.daily;
  late int _times = _row?.frequencyType == FrequencyType.multiplePerWeek
      ? _row!.targetCount
      : 3;
  late final Set<int> _days = {
    for (final d in _row?.weekdays?.split(',') ?? <String>[]) int.parse(d),
  };
  late bool _byInterval = _row?.intervalDays != null;
  late String _start = _row?.startDate ?? dateKey(DateTime.now());
  String? _nameError, _scheduleError;

  @override
  void dispose() {
    _name.dispose();
    _every.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final custom = _type == FrequencyType.custom;
    final every = int.tryParse(_every.text.trim());
    setState(() {
      _nameError = name.isEmpty ? 'Enter a name' : null;
      _scheduleError = !custom
          ? null
          : _byInterval
          ? (every == null || every < 1 || every > 365
                ? 'Enter a number from 1 to 365'
                : null)
          : (_days.isEmpty ? 'Choose at least one day' : null);
    });
    if (_nameError != null || _scheduleError != null) return;
    Navigator.pop(
      context,
      HabitInput(
        name: name,
        type: _type,
        startDate: _start,
        timesPerWeek: _times,
        weekdays: custom && !_byInterval ? _days : const {},
        intervalDays: custom && _byInterval ? every : null,
      ),
    );
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_start),
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _start = dateKey(picked));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_row == null ? 'New habit' : 'Edit habit'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: _nameError,
                ),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: Gap.m),
              Wrap(
                spacing: Gap.s,
                children: [
                  for (final (type, label) in const [
                    (FrequencyType.daily, 'Daily'),
                    (FrequencyType.weekly, 'Weekly'),
                    (FrequencyType.multiplePerWeek, 'Times per week'),
                    (FrequencyType.custom, 'Custom'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _type == type,
                      onSelected: (_) => setState(() => _type = type),
                    ),
                ],
              ),
              if (_type == FrequencyType.multiplePerWeek)
                Row(
                  children: [
                    IconButton(
                      onPressed: _times > 1
                          ? () => setState(() => _times--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text('$_times per week'),
                    IconButton(
                      onPressed: _times < 7
                          ? () => setState(() => _times++)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              if (_type == FrequencyType.custom) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repeat every N days'),
                  value: _byInterval,
                  onChanged: (v) => setState(() => _byInterval = v),
                ),
                if (_byInterval)
                  TextField(
                    controller: _every,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Days'),
                  )
                else
                  Wrap(
                    spacing: Gap.xs,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                          label: Text(weekdayNames[d - 1]),
                          selected: _days.contains(d),
                          onSelected: (on) => setState(
                            () => on ? _days.add(d) : _days.remove(d),
                          ),
                        ),
                    ],
                  ),
                if (_scheduleError != null)
                  Text(
                    _scheduleError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
              const SizedBox(height: Gap.m),
              if (_row == null)
                TextButton.icon(
                  onPressed: _pickStart,
                  icon: const Icon(Icons.event),
                  label: Text('Starts $_start'),
                )
              else
                Text('Started $_start. Changes apply from today.'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
