import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/reminder_dialog.dart';
import '../widgets/reminder_tile.dart';
import '../widgets/ui_helpers.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GardenModel>().loadReminders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<GardenModel>();
    final Widget body;
    if (model.remindersLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.remindersError != null) {
      body = ErrorView(
        message: model.remindersError!,
        onRetry: () => context.read<GardenModel>().loadReminders(),
      );
    } else if (model.reminders.isEmpty) {
      body = const Center(child: Text('Напоминаний пока нет'));
    } else {
      body = ListView.builder(
        key: const PageStorageKey('reminders'),
        itemCount: model.reminders.length,
        itemBuilder: (context, index) {
          final reminder = model.reminders[index];
          return ReminderTile(
            key: ValueKey(reminder.id),
            reminder: reminder,
            plantName: model.plantName(reminder.plantId),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Напоминания'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: model.remindersLoading
                ? null
                : () => context.read<GardenModel>().loadReminders(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: body,
      floatingActionButton:
          model.remindersLoading || model.remindersError != null
          ? null
          : FloatingActionButton(
              tooltip: 'Добавить напоминание',
              child: const Icon(Icons.add),
              onPressed: () {
                if (model.choices.isEmpty) {
                  showMessage(context, 'Сначала добавьте растение');
                  return;
                }
                showDialog<void>(
                  context: context,
                  builder: (_) => ReminderDialog(plants: model.choices),
                );
              },
            ),
    );
  }
}
