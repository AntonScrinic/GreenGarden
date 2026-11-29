import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/models/reminder.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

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

  String _plantName(String plantId) {
    final match = mockPlants.where((p) => p.id == plantId);
    return match.isNotEmpty ? match.first.name : 'Unknown plant';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.reminders),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: mockReminders.length,
        itemBuilder: (context, index) {
          final reminder = mockReminders[index];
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
                '${_plantName(reminder.plantId)} · ${_reminderLabel(reminder.type)}',
                style: reminder.isDone
                    ? const TextStyle(decoration: TextDecoration.lineThrough)
                    : null,
              ),
              subtitle: Text('Due: ${_formatDate(reminder.dueDate)}'),
              trailing: Checkbox(
                value: reminder.isDone,
                onChanged: (_) {},
              ),
            ),
          );
        },
      ),
    );
  }
}
