import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../data/mock/mock_data.dart';

class WateringLogScreen extends StatelessWidget {
  final String? plantId;

  const WateringLogScreen({super.key, this.plantId});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  void _showMarkWateredDialog(BuildContext context) {
    final noteController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.markWatered),
        content: TextField(
          controller: noteController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: AppStrings.note,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final targetId = plantId ?? mockPlants.first.id;
    final logs = mockWateringLogs
        .where((l) => l.plantId == targetId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.wateringLog),
      ),
      body: logs.isEmpty
          ? Center(
              child: Text(
                'No watering records yet',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: logs.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final log = logs[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cs.secondaryContainer,
                    child: Icon(
                      Icons.water_drop,
                      color: cs.onSecondaryContainer,
                    ),
                  ),
                  title: Text(_formatDate(log.date)),
                  subtitle: log.note != null ? Text(log.note!) : null,
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMarkWateredDialog(context),
        icon: const Icon(Icons.water_drop_outlined),
        label: const Text(AppStrings.markWatered),
      ),
    );
  }
}
