import 'reminder.dart';
import 'repositories.dart';
import 'result.dart';
import 'http_api.dart';

class HttpReminderRepository implements ReminderRepository {
  HttpReminderRepository(this.api);
  final HttpApi api;
  @override
  Future<Result<List<Reminder>>> fetchAll({int? plantId}) =>
      api.collection('/reminders', Reminder.fromJson, plantId: plantId);
  @override
  Future<Result<Reminder>> create(Reminder item) => api.request(
    'POST',
    '/reminders',
    body: item.toJson(),
    expected: 201,
    decode: (body) => Reminder.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<Reminder>> update(Reminder item) => api.request(
    'PUT',
    '/reminders/${item.id}',
    body: item.toJson(),
    decode: (body) => Reminder.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<void>> delete(int id) => api.request<void>(
    'DELETE',
    '/reminders/$id',
    expected: 204,
    decode: (_) {},
  );
}
