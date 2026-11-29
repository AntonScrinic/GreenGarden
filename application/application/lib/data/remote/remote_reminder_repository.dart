import '../models/reminder.dart';
import '../repositories/i_reminder_repository.dart';
import 'api_client.dart';

class RemoteReminderRepository implements IReminderRepository {
  RemoteReminderRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Reminder>> getReminders({String? plantId}) =>
      api.collection('/reminders', Reminder.fromJson, plantId: plantId);

  @override
  Future<Reminder> addReminder(Reminder item) => api.run(() async {
    final body = item.toJson()..remove('id');
    final response = await api.dio.post<Map<String, dynamic>>(
      '/reminders',
      data: body,
    );
    return Reminder.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<Reminder> updateReminder(Reminder item) => api.run(() async {
    final response = await api.dio.put<Map<String, dynamic>>(
      '/reminders/${Uri.encodeComponent(item.id)}',
      data: item.toJson(),
    );
    return Reminder.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<void> deleteReminder(String id) => api.run(() async {
    await api.dio.delete<dynamic>('/reminders/${Uri.encodeComponent(id)}');
  });
}
