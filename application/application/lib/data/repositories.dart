import 'plant.dart';
import 'watering_log.dart';
import 'reminder.dart';
import 'result.dart';

abstract class PlantRepository {
  Future<Result<List<Plant>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  });
  Future<Result<Plant>> fetchById(int id);
  Future<Result<Plant>> create(Plant plant);
  Future<Result<Plant>> update(Plant plant);
  Future<Result<void>> delete(int id);
  Future<Result<int>> count();
}

abstract class WateringRepository {
  Future<Result<List<WateringLog>>> fetchAll({int? plantId});
  Future<Result<WateringLog>> create(WateringLog log);
  Future<Result<void>> delete(int id);
}

abstract class ReminderRepository {
  Future<Result<List<Reminder>>> fetchAll({int? plantId});
  Future<Result<Reminder>> create(Reminder reminder);
  Future<Result<Reminder>> update(Reminder reminder);
  Future<Result<void>> delete(int id);
}
