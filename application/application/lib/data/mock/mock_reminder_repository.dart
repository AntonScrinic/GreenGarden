import '../models/reminder.dart';
import '../repositories/i_reminder_repository.dart';
import 'mock_data.dart';

class MockReminderRepository implements IReminderRepository {
  final List<Reminder> _reminders = List<Reminder>.from(mockReminders);

  @override
  Future<List<Reminder>> getReminders({String? plantId}) async {
    final result = plantId == null
        ? List<Reminder>.from(_reminders)
        : _reminders.where((r) => r.plantId == plantId).toList();
    result.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return List<Reminder>.unmodifiable(result);
  }

  @override
  Future<Reminder> addReminder(Reminder reminder) async {
    final created = reminder.id.isEmpty
        ? reminder.copyWith(id: 'rem-${DateTime.now().millisecondsSinceEpoch}')
        : reminder;
    _reminders.add(created);
    return created;
  }

  @override
  Future<Reminder> updateReminder(Reminder reminder) async {
    final index = _reminders.indexWhere((r) => r.id == reminder.id);
    if (index == -1) {
      throw StateError('Reminder not found: ${reminder.id}');
    }
    _reminders[index] = reminder;
    return reminder;
  }

  @override
  Future<void> deleteReminder(String id) async {
    _reminders.removeWhere((r) => r.id == id);
  }
}
