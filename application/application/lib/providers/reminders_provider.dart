import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/reminder.dart';
import 'repositories_provider.dart';

class RemindersNotifier extends AsyncNotifier<List<Reminder>> {
  RemindersNotifier(this.plantId);

  final String? plantId;

  @override
  Future<List<Reminder>> build() {
    return ref.watch(reminderRepositoryProvider).getReminders(plantId: plantId);
  }

  void _syncRelatedProviders(String targetPlantId) {
    if (plantId != null) {
      ref.invalidate(remindersProvider(null));
    } else {
      ref.invalidate(remindersProvider(targetPlantId));
    }
  }

  Future<void> toggleDone(Reminder reminder) async {
    final updated = await ref
        .read(reminderRepositoryProvider)
        .updateReminder(reminder.copyWith(isDone: !reminder.isDone));
    final current = state.value ?? [];
    state = AsyncData([
      for (final item in current) item.id == updated.id ? updated : item,
    ]);
    _syncRelatedProviders(reminder.plantId);
  }

  Future<void> addReminder(Reminder reminder) async {
    final created =
        await ref.read(reminderRepositoryProvider).addReminder(reminder);
    final current = state.value ?? [];
    state = AsyncData([...current, created]);
    _syncRelatedProviders(created.plantId);
  }

  Future<void> deleteReminder(Reminder reminder) async {
    await ref.read(reminderRepositoryProvider).deleteReminder(reminder.id);
    final current = state.value ?? [];
    state = AsyncData(current.where((r) => r.id != reminder.id).toList());
    _syncRelatedProviders(reminder.plantId);
  }

  Future<void> clearCompleted() async {
    final current = state.value ?? [];
    final completed = current.where((r) => r.isDone).toList();
    if (completed.isEmpty) return;

    final repo = ref.read(reminderRepositoryProvider);
    for (final reminder in completed) {
      await repo.deleteReminder(reminder.id);
    }
    state = AsyncData(current.where((r) => !r.isDone).toList());

    for (final affectedPlantId in completed.map((r) => r.plantId).toSet()) {
      _syncRelatedProviders(affectedPlantId);
    }
  }
}

final remindersProvider =
    AsyncNotifierProvider.family<RemindersNotifier, List<Reminder>, String?>(
  RemindersNotifier.new,
);
