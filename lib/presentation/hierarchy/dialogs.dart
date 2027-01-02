import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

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
            if (widget.hasDescription) const SizedBox(height: Gap.m),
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
