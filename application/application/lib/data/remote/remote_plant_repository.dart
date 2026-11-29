import '../models/plant.dart';
import '../repositories/i_plant_repository.dart';
import 'api_client.dart';

class RemotePlantRepository implements IPlantRepository {
  RemotePlantRepository(this.api);
  final ApiClient api;
  @override
  Future<List<Plant>> getPlants({
    int page = 1,
    int limit = 20,
    String? search,
  }) => api.collection(
    '/plants',
    Plant.fromJson,
    page: page,
    limit: limit,
    search: search,
  );

  @override
  Future<Plant> getPlant(String id) => api.run(() async {
    final response = await api.dio.get<Map<String, dynamic>>(
      '/plants/${Uri.encodeComponent(id)}',
    );
    return Plant.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<Plant> createPlant(Plant item) => api.run(() async {
    final body = item.toJson()..remove('id');
    final response = await api.dio.post<Map<String, dynamic>>(
      '/plants',
      data: body,
    );
    return Plant.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<Plant> updatePlant(Plant item) => api.run(() async {
    final response = await api.dio.put<Map<String, dynamic>>(
      '/plants/${Uri.encodeComponent(item.id)}',
      data: item.toJson(),
    );
    return Plant.fromJson(api.modelJson(response.data!));
  });
  @override
  Future<void> deletePlant(String id) => api.run(() async {
    await api.dio.delete<dynamic>('/plants/${Uri.encodeComponent(id)}');
  });
}
