import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/models/plant.dart';
import '../../../data/models/reminder.dart';

class PlantDetailScreen extends StatelessWidget {
  final Plant? plant;

  const PlantDetailScreen({super.key, this.plant});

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

  @override
  Widget build(BuildContext context) {
    final currentPlant = plant ?? mockPlants.first;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final logs = mockWateringLogs
        .where((l) => l.plantId == currentPlant.id)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final reminders =
        mockReminders.where((r) => r.plantId == currentPlant.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(currentPlant.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: AppStrings.editPlant,
            onPressed: () => context.push(
              '/plants/${currentPlant.id}/edit',
              extra: currentPlant,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // Photo header
          Container(
            height: 220,
            width: double.infinity,
            color: cs.primaryContainer,
            child: currentPlant.photoUrl != null
                ? Image.network(
                    currentPlant.photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.local_florist_rounded,
                      size: 80,
                      color: cs.onPrimaryContainer,
                    ),
                  )
                : Icon(
                    Icons.local_florist_rounded,
                    size: 80,
                    color: cs.onPrimaryContainer,
                  ),
          ),

          // Main plant info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentPlant.name,
                  style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  currentPlant.species,
                  style: tt.titleMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.water_drop_outlined, size: 18, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Water every ${currentPlant.wateringIntervalDays} days',
                      style: tt.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Watering History section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Watering History',
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: () =>
                      context.push('/plants/${currentPlant.id}/watering'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(AppStrings.wateringLog),
                ),
              ],
            ),
          ),
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'No watering records yet',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          else
            ...logs.map(
              (log) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: cs.secondaryContainer,
                  child: Icon(
                    Icons.water_drop,
                    size: 20,
                    color: cs.onSecondaryContainer,
                  ),
                ),
                title: Text(_formatDate(log.date)),
                subtitle: log.note != null ? Text(log.note!) : null,
              ),
            ),

          const Divider(height: 24),

          // Reminders section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              AppStrings.reminders,
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (reminders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'No reminders',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          else
            ...reminders.map(
              (reminder) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: reminder.isDone
                      ? cs.surfaceContainerHighest
                      : cs.tertiaryContainer,
                  child: Icon(
                    _reminderIcon(reminder.type),
                    size: 20,
                    color: reminder.isDone
                        ? cs.onSurfaceVariant
                        : cs.onTertiaryContainer,
                  ),
                ),
                title: Text(_reminderLabel(reminder.type)),
                subtitle: Text('Due: ${_formatDate(reminder.dueDate)}'),
                trailing: Icon(
                  reminder.isDone
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: reminder.isDone ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
