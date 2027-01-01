import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/weights.dart';

const nodeIcons = <String, IconData>{
  'person': Icons.person,
  'fitness': Icons.fitness_center,
  'health': Icons.favorite,
  'book': Icons.menu_book,
  'mind': Icons.self_improvement,
  'work': Icons.work,
  'talk': Icons.forum,
  'star': Icons.star,
};

const nodeColors = <Color>[
  AppColors.emerald,
  AppColors.indigo,
  AppColors.amber,
  AppColors.rose,
  AppColors.sky,
];

typedef NodeForm = ({String name, String description, String icon, int color});

Future<NodeForm?> showNodeDialog(
  BuildContext context, {
  required String title,
  NodeForm? initial,
  bool hasDescription = false,
  bool hasStyle = true,
}) => showDialog<NodeForm>(
  context: context,
  builder: (_) => _NodeDialog(title, initial, hasDescription, hasStyle),
);

class _NodeDialog extends StatefulWidget {
  const _NodeDialog(
    this.title,
    this.initial,
    this.hasDescription,
    this.hasStyle,
  );
  final String title;
  final NodeForm? initial;
  final bool hasDescription, hasStyle;

  @override
  State<_NodeDialog> createState() => _NodeDialogState();
}

class _NodeDialogState extends State<_NodeDialog> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  late String _icon = widget.initial?.icon ?? 'person';
  late int _color = widget.initial?.color ?? nodeColors.first.toARGB32();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    Navigator.pop<NodeForm>(context, (
      name: name,
      description: _description.text.trim(),
      icon: _icon,
      color: _color,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: 'Name', errorText: _error),
              onSubmitted: (_) => _save(),
            ),
            if (widget.hasDescription)
              TextField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            if (widget.hasStyle) ...[
              const SizedBox(height: Gap.m),
              Wrap(
                spacing: Gap.xs,
                children: [
                  for (final e in nodeIcons.entries)
                    IconButton(
                      isSelected: _icon == e.key,
                      style: IconButton.styleFrom(
                        backgroundColor: _icon == e.key ? AppColors.line : null,
                      ),
                      onPressed: () => setState(() => _icon = e.key),
                      icon: Icon(e.value),
                    ),
                ],
              ),
              const SizedBox(height: Gap.s),
              Wrap(
                spacing: Gap.xs,
                children: [
                  for (final c in nodeColors)
                    IconButton(
                      onPressed: () => setState(() => _color = c.toARGB32()),
                      icon: Icon(
                        _color == c.toARGB32()
                            ? Icons.check_circle
                            : Icons.circle,
                        color: c,
                      ),
                    ),
                ],
              ),
            ],
          ],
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

Future<bool> confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text('Everything inside it will be deleted too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

typedef WeightItem = ({String id, String name, double weight});

Future<Map<String, double>?> showWeightsDialog(
  BuildContext context,
  String title,
  List<WeightItem> items,
) => showDialog<Map<String, double>>(
  context: context,
  builder: (_) => _WeightsDialog(title, items),
);

class _WeightsDialog extends StatefulWidget {
  const _WeightsDialog(this.title, this.items);
  final String title;
  final List<WeightItem> items;

  @override
  State<_WeightsDialog> createState() => _WeightsDialogState();
}

class _WeightsDialogState extends State<_WeightsDialog> {
  late final _fields = {
    for (final a in widget.items)
      a.id: TextEditingController(
        text: a.weight.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), ''),
      ),
  };

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = {
      for (final e in _fields.entries)
        e.key: double.tryParse(e.value.text.trim()) ?? -1,
    };
    // At most 2 decimals and no negatives.
    final valid = values.values.every(
      (v) => v >= 0 && (v * 100 - (v * 100).round()).abs() < 1e-6,
    );
    final ok = valid && totals100(values.values);
    final total = values.values.where((v) => v >= 0).fold(0.0, (a, b) => a + b);

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final a in widget.items)
                TextField(
                  controller: _fields[a.id],
                  decoration: InputDecoration(
                    labelText: a.name,
                    suffixText: '%',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              const SizedBox(height: Gap.m),
              Text(
                ok
                    ? 'Total: 100%'
                    : 'Total: ${total.toStringAsFixed(2)}%. It must be exactly 100%.',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: ok ? () => Navigator.pop(context, values) : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
