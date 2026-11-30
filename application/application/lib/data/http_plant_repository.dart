import 'plant.dart';
import 'repositories.dart';
import 'result.dart';
import 'http_api.dart';

class HttpPlantRepository implements PlantRepository {
  HttpPlantRepository(this.api);
  final HttpApi api;
  @override
  Future<Result<List<Plant>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  }) => api.request(
    'GET',
    '/plants',
    query: {'page': '$page', 'limit': '$limit', 'search': ?search},
    decode: (body) => (body['items'] as List)
        .map((j) => Plant.fromJson(j as Map<String, dynamic>))
        .toList(),
  );
  @override
  Future<Result<Plant>> fetchById(int id) => api.request(
    'GET',
    '/plants/$id',
    decode: (body) => Plant.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<int>> count() => api.request(
    'GET',
    '/plants',
    query: {'limit': '1'},
    decode: (body) => body['total'] as int,
  );
  @override
  Future<Result<Plant>> create(Plant item) => api.request(
    'POST',
    '/plants',
    body: item.toJson(),
    expected: 201,
    decode: (body) => Plant.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<Plant>> update(Plant item) => api.request(
    'PUT',
    '/plants/${item.id}',
    body: item.toJson(),
    decode: (body) => Plant.fromJson(body as Map<String, dynamic>),
  );
  @override
  Future<Result<void>> delete(int id) =>
      api.request<void>('DELETE', '/plants/$id', expected: 204, decode: (_) {});
}
