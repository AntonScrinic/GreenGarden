import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/request_error.dart';
import '../../../core/ui_action.dart';
import '../../../data/models/plant.dart';
import '../../../data/models/reminder.dart';
import '../../../providers/plants_provider.dart';
import '../../../providers/reminders_provider.dart';

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}

String _reminderLabel(ReminderType type) {
  switch (type) {
    case ReminderType.watering:
      return 'Watering';
    case ReminderType.fertilizing:
      return 'Fertilizing';
    case ReminderType.repotting:
      return 'Repotting';
    case ReminderType.other:
      return 'Other';
  }
}

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  IconData _reminderIcon(ReminderType type) {
    switch (type) {
      case ReminderType.watering:
        return Icons.water_drop_outlined;
      case ReminderType.fertilizing:
        return Icons.science_outlined;
      case ReminderType.repotting:
        return Icons.yard_outlined;
      case ReminderType.other:
        return Icons.notifications_outlined;
    }
  }

  String _plantName(List<Plant> plants, String plantId) {
    final match = plants.where((p) => p.id == plantId);
    return match.isNotEmpty ? match.first.name : 'Unknown plant';
  }

  Future<void> _showAddReminderDialog(
    BuildContext context,
    WidgetRef ref,
    List<Plant> plants,
  ) async {
    if (plants.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Add a plant first')));
      return;
    }

    final reminder = await showDialog<Reminder>(
      context: context,
      builder: (_) => _AddReminderDialog(plants: plants),
    );
    if (reminder != null) {
      if (!context.mounted) return;
      await runUiAction(
        context,
        () => ref.read(remindersProvider(null).notifier).addReminder(reminder),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final remindersAsync = ref.watch(remindersProvider(null));
    final plants = ref.watch(plantsProvider).value ?? [];
    final hasCompleted = remindersAsync.value?.any((r) => r.isDone) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.reminders),
        actions: [
          if (hasCompleted)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear completed',
              onPressed: () => runUiAction(
                context,
                () =>
                    ref.read(remindersProvider(null).notifier).clearCompleted(),
              ),
            ),
        ],
      ),
      body: remindersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => RequestError(
          error: error,
          onRetry: () => ref.invalidate(remindersProvider(null)),
        ),
        data: (reminders) {
          if (reminders.isEmpty) {
            return Center(
              child: Text(
                'No reminders yet',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 88),
            itemCount: reminders.length,
            itemBuilder: (context, index) {
              final reminder = reminders[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: reminder.isDone
                        ? cs.surfaceContainerHighest
                        : cs.tertiaryContainer,
                    child: Icon(
                      _reminderIcon(reminder.type),
                      color: reminder.isDone
                          ? cs.onSurfaceVariant
                          : cs.onTertiaryContainer,
                    ),
                  ),
                  title: Text(
                    '${_plantName(plants, reminder.plantId)} · ${_reminderLabel(reminder.type)}',
                    style: reminder.isDone
                        ? const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          )
                        : null,
                  ),
                  subtitle: Text('Due: ${_formatDate(reminder.dueDate)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: reminder.isDone,
                        onChanged: (_) => runUiAction(
                          context,
                          () => ref
                              .read(remindersProvider(null).notifier)
                              .toggleDone(reminder),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: AppStrings.delete,
                        onPressed: () => runUiAction(
                          context,
                          () => ref
                              .read(remindersProvider(null).notifier)
                              .deleteReminder(reminder),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddReminderDialog(context, ref, plants),
        tooltip: 'Add reminder',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AddReminderDialog extends StatefulWidget {
  final List<Plant> plants;

  const _AddReminderDialog({required this.plants});

  @override
  State<_AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<_AddReminderDialog> {
  late String _selectedPlantId;
  ReminderType _selectedType = ReminderType.watering;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 3));

  @override
  void initState() {
    super.initState();
    _selectedPlantId = widget.plants.first.id;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Reminder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedPlantId,
            decoration: const InputDecoration(labelText: 'Plant'),
            items: widget.plants
                .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedPlantId = value);
              }
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<ReminderType>(
            initialValue: _selectedType,
            decoration: const InputDecoration(labelText: 'Type'),
            items: ReminderType.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(_reminderLabel(t)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedType = value);
              }
            },
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Due date'),
            subtitle: Text(_formatDate(_selectedDate)),
            onTap: _pickDate,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              Reminder(
                id: '',
                plantId: _selectedPlantId,
                type: _selectedType,
                dueDate: _selectedDate,
                isDone: false,
              ),
            );
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
