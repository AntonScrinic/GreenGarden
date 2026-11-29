import '../models/watering_log.dart';

abstract class IWateringLogRepository {
  Future<List<WateringLog>> getLogs({String? plantId});
  Future<WateringLog> addLog(WateringLog log);
  Future<void> deleteLog(String id);
}
