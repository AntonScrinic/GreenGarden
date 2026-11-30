import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/plant_photo.dart';
import '../widgets/reminder_tile.dart';
import '../widgets/ui_helpers.dart';

class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({super.key, required this.id});
  final int id;
  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  bool _deleting = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GardenModel>().loadDetail(widget.id);
    });
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Удалить растение и его записи?') || !mounted) {
      return;
    }
    setState(() => _deleting = true);
    final error = await context.read<GardenModel>().deletePlant(widget.id);
    if (!mounted) return;
    setState(() => _deleting = false);
    showMessage(context, error ?? 'Растение удалено');
    if (error == null) context.go('/plants');
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<GardenModel>();
    if (model.detailId != widget.id || model.detailLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (model.detailError != null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: model.detailError!,
          onRetry: () => context.read<GardenModel>().loadDetail(widget.id),
        ),
      );
    }
    final plant = model.selectedPlant;
    if (plant == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Растение не существует')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(plant.name),
        actions: [
          IconButton(
            tooltip: 'Редактировать',
            onPressed: _deleting
                ? null
                : () => context.push('/plants/${widget.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Удалить',
            onPressed: _deleting ? null : _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PlantPhoto(url: plant.photoUrl),
          const SizedBox(height: 16),
          if (plant.species.isNotEmpty) Text(plant.species),
          Text('Поливать раз в ${plant.wateringIntervalDays} дн.'),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => context.push('/plants/${widget.id}/watering'),
            child: const Text('Журнал полива'),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Последние поливы'),
          ),
          if (model.detailLogs.isEmpty) const Text('Поливов пока нет'),
          for (final log in model.detailLogs.take(3))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(formatDate(log.date)),
              subtitle: log.note == null ? null : Text(log.note!),
            ),
          const Divider(),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Напоминания'),
          ),
          if (model.detailRemindersError != null)
            ErrorView(
              message: model.detailRemindersError!,
              onRetry: () => context.read<GardenModel>().loadDetail(widget.id),
            )
          else if (model.detailReminders.isEmpty)
            const Text('Напоминаний пока нет'),
          for (final reminder
              in model.detailRemindersError == null
                  ? model.detailReminders
                  : [])
            ReminderTile(
              key: ValueKey(reminder.id),
              reminder: reminder,
              plantName: plant.name,
            ),
        ],
      ),
    );
  }
}
