import '../models/reminder.dart';

abstract class IReminderRepository {
  Future<List<Reminder>> getReminders({String? plantId});
  Future<Reminder> addReminder(Reminder reminder);
  Future<Reminder> updateReminder(Reminder reminder);
  Future<void> deleteReminder(String id);
}
