import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_exception.dart';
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
    try {
      await ref
          .read(reminderRepositoryProvider)
          .updateReminder(reminder.copyWith(isDone: !reminder.isDone));
      ref.invalidateSelf();
      _syncRelatedProviders(reminder.plantId);
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Reminder>>(failure, stack);
      throw failure;
    }
  }

  Future<void> addReminder(Reminder reminder) async {
    try {
      final created = await ref
          .read(reminderRepositoryProvider)
          .addReminder(reminder);
      ref.invalidateSelf();
      _syncRelatedProviders(created.plantId);
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Reminder>>(failure, stack);
      throw failure;
    }
  }

  Future<void> deleteReminder(Reminder reminder) async {
    try {
      await ref.read(reminderRepositoryProvider).deleteReminder(reminder.id);
      ref.invalidateSelf();
      _syncRelatedProviders(reminder.plantId);
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Reminder>>(failure, stack);
      throw failure;
    }
  }

  Future<void> clearCompleted() async {
    try {
      final current =
          state.value ??
          await ref
              .read(reminderRepositoryProvider)
              .getReminders(plantId: plantId);
      final completed = current.where((r) => r.isDone).toList();
      if (completed.isEmpty) return;

      final repo = ref.read(reminderRepositoryProvider);
      for (final reminder in completed) {
        await repo.deleteReminder(reminder.id);
        _syncRelatedProviders(reminder.plantId);
      }
      ref.invalidateSelf();
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Reminder>>(failure, stack);
      throw failure;
    }
  }
}

final remindersProvider =
    AsyncNotifierProvider.family<RemindersNotifier, List<Reminder>, String?>(
      RemindersNotifier.new,
    );
