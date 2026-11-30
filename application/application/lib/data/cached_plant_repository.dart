import 'dart:convert';

import 'local/cache_access.dart';
import 'plant.dart';
import 'repositories.dart';
import 'result.dart';

class CachedPlantRepository implements PlantRepository {
  CachedPlantRepository(this.remote, this.cache);
  final PlantRepository remote;
  final CacheAccess cache;
  @override
  Future<Result<List<Plant>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  }) {
    final key = jsonEncode([page, limit, search ?? '']);
    return cache.read(
      () => remote.fetchAll(page: page, limit: limit, search: search),
      (owner) =>
          cache.db.plants(owner, key, page: page, limit: limit, search: search),
      (owner, value) => cache.db.savePlants(owner, key, value),
    );
  }

  @override
  Future<Result<Plant>> fetchById(int id) => cache.read(
    () => remote.fetchById(id),
    (owner) => cache.db.plant(owner, id),
    (owner, value) => cache.db.savePlant(owner, value, invalidatePages: false),
  );
  @override
  Future<Result<int>> count() => cache.read(
    remote.count,
    (owner) async => await cache.db.snapshot(owner, 'plant_count', '') as int?,
    (owner, value) async => cache.db.putSnapshot(
      await cache.db.database,
      owner,
      'plant_count',
      '',
      value,
    ),
  );
  @override
  Future<Result<Plant>> create(Plant plant) => cache.write(
    () => remote.create(plant),
    (owner, value) => cache.db.savePlant(owner, value, created: true),
  );
  @override
  Future<Result<Plant>> update(Plant plant) => cache.write(
    () => remote.update(plant),
    (owner, value) => cache.db.savePlant(owner, value),
  );
  @override
  Future<Result<void>> delete(int id) => cache.write(
    () => remote.delete(id),
    (owner, _) => cache.db.deletePlant(owner, id),
  );
}
