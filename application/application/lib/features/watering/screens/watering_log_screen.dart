import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/request_error.dart';
import '../../../core/ui_action.dart';
import '../../../providers/watering_log_provider.dart';

class WateringLogScreen extends ConsumerWidget {
  final String? plantId;

  const WateringLogScreen({super.key, this.plantId});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  Future<void> _showMarkWateredDialog(
    BuildContext context,
    WidgetRef ref,
    String targetId,
  ) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _MarkWateredDialog(),
    );
    if (note != null && context.mounted) {
      final success = await runUiAction(
        context,
        () =>
            ref.read(wateringLogProvider(targetId).notifier).addLog(note: note),
      );
      if (!success) return;
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Watering marked')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final targetId = plantId ?? 'plant-1';
    final logsAsync = ref.watch(wateringLogProvider(targetId));

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.wateringLog)),
      body: logsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => RequestError(
          error: error,
          onRetry: () => ref.invalidate(wateringLogProvider(targetId)),
        ),
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Text(
                'No watering records yet',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: logs.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final log = logs[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: cs.secondaryContainer,
                  child: Icon(Icons.water_drop, color: cs.onSecondaryContainer),
                ),
                title: Text(_formatDate(log.date)),
                subtitle: log.note != null ? Text(log.note!) : null,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMarkWateredDialog(context, ref, targetId),
        icon: const Icon(Icons.water_drop_outlined),
        label: const Text(AppStrings.markWatered),
      ),
    );
  }
}

class _MarkWateredDialog extends StatefulWidget {
  const _MarkWateredDialog();

  @override
  State<_MarkWateredDialog> createState() => _MarkWateredDialogState();
}

class _MarkWateredDialogState extends State<_MarkWateredDialog> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.markWatered),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _noteController,
          maxLines: 3,
          decoration: const InputDecoration(labelText: AppStrings.note),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_noteController.text);
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
