import 'watering_log.dart';
import 'repositories.dart';
import 'result.dart';
import 'http_api.dart';

class HttpWateringRepository implements WateringRepository {
  HttpWateringRepository(this.api);
  final HttpApi api;
  @override
  Future<Result<List<WateringLog>>> fetchAll({int? plantId}) =>
      api.collection('/watering-logs', WateringLog.fromJson, plantId: plantId);
  @override
  Future<Result<WateringLog>> create(WateringLog item) => api.request(
    'POST',
    '/watering-logs',
    body: item.toJson(),
    expected: 201,
    decode: (body) => WateringLog.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<void>> delete(int id) => api.request<void>(
    'DELETE',
    '/watering-logs/$id',
    expected: 204,
    decode: (_) {},
  );
}
