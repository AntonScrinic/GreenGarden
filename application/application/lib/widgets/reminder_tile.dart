import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/reminder.dart';
import '../models/garden_model.dart';
import 'ui_helpers.dart';

class ReminderTile extends StatefulWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    required this.plantName,
  });
  final Reminder reminder;
  final String plantName;
  @override
  State<ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends State<ReminderTile> {
  bool _busy = false;
  Future<void> _toggle() async {
    setState(() => _busy = true);
    final error = await context.read<GardenModel>().saveReminder(
      widget.reminder.toggle(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Напоминание обновлено');
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Удалить напоминание?') || !mounted) return;
    setState(() => _busy = true);
    final error = await context.read<GardenModel>().deleteReminder(
      widget.reminder.id,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Напоминание удалено');
  }

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Checkbox(
      value: widget.reminder.isDone,
      onChanged: _busy ? null : (_) => _toggle(),
    ),
    title: Text(
      '${widget.plantName} · ${reminderTypes[widget.reminder.type] ?? widget.reminder.type}',
    ),
    subtitle: Text(formatDate(widget.reminder.dueDate)),
    trailing: IconButton(
      tooltip: 'Удалить',
      icon: const Icon(Icons.delete_outline),
      onPressed: _busy ? null : _delete,
    ),
  );
}
