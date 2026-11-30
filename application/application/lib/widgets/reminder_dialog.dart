import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/plant.dart';
import '../data/reminder.dart';
import '../models/garden_model.dart';
import 'ui_helpers.dart';

class ReminderDialog extends StatefulWidget {
  const ReminderDialog({super.key, required this.plants});
  final List<Plant> plants;
  @override
  State<ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<ReminderDialog> {
  final _form = GlobalKey<FormState>();
  late int _plantId = widget.plants.first.id;
  String _type = 'watering';
  DateTime _date = DateTime.now().add(const Duration(days: 3));
  bool _busy = false;
  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final error = await context.read<GardenModel>().saveReminder(
      Reminder(plantId: _plantId, type: _type, dueDate: _date),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Напоминание добавлено');
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Новое напоминание'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _plantId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Растение'),
              items: [
                for (final p in widget.plants)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _plantId = value!),
              validator: (v) => v == null ? 'Выберите растение' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Тип'),
              items: [
                for (final entry in reminderTypes.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _type = value!),
              validator: (v) => v == null ? 'Выберите тип' : null,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(formatDate(_date)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _busy ? null : _pickDate,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Отмена'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: Text(_busy ? 'Подождите…' : 'Сохранить'),
      ),
    ],
  );
}
