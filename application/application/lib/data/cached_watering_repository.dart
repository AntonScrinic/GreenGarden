import 'local/cache_access.dart';
import 'watering_log.dart';
import 'repositories.dart';
import 'result.dart';

class CachedWateringRepository implements WateringRepository {
  CachedWateringRepository(this.remote, this.cache);
  final WateringRepository remote;
  final CacheAccess cache;
  @override
  Future<Result<List<WateringLog>>> fetchAll({int? plantId}) => cache.read(
    () => remote.fetchAll(plantId: plantId),
    (owner) => cache.db.logs(owner, plantId),
    (owner, value) => cache.db.saveLogs(owner, plantId, value),
  );
  @override
  Future<Result<WateringLog>> create(WateringLog log) => cache.write(
    () => remote.create(log),
    (owner, value) => cache.db.saveLog(owner, value),
  );
  @override
  Future<Result<void>> delete(int id) => cache.write(
    () => remote.delete(id),
    (owner, _) => cache.db.deleteLog(owner, id),
  );
}
