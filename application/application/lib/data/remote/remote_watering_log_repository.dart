import '../models/watering_log.dart';
import '../repositories/i_watering_log_repository.dart';
import 'api_client.dart';

class RemoteWateringLogRepository implements IWateringLogRepository {
  RemoteWateringLogRepository(this.api);
  final ApiClient api;
  @override
  Future<List<WateringLog>> getLogs({String? plantId}) =>
      api.collection('/watering-logs', WateringLog.fromJson, plantId: plantId);

  @override
  Future<WateringLog> addLog(WateringLog item) => api.run(() async {
    final body = item.toJson()..remove('id');
    final response = await api.dio.post<Map<String, dynamic>>(
      '/watering-logs',
      data: body,
    );
    return WateringLog.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<void> deleteLog(String id) => api.run(() async {
    await api.dio.delete<dynamic>('/watering-logs/${Uri.encodeComponent(id)}');
  });
}
