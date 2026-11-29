import '../models/watering_log.dart';
import '../repositories/i_watering_log_repository.dart';
import 'mock_data.dart';

class MockWateringLogRepository implements IWateringLogRepository {
  final List<WateringLog> _logs = List<WateringLog>.from(mockWateringLogs);

  @override
  Future<List<WateringLog>> getLogs({String? plantId}) async {
    final result = plantId == null
        ? List<WateringLog>.from(_logs)
        : _logs.where((l) => l.plantId == plantId).toList();
    result.sort((a, b) => b.date.compareTo(a.date));
    return List<WateringLog>.unmodifiable(result);
  }

  @override
  Future<WateringLog> addLog(WateringLog log) async {
    final created = log.id.isEmpty
        ? log.copyWith(id: 'log-${DateTime.now().millisecondsSinceEpoch}')
        : log;
    _logs.add(created);
    return created;
  }

  @override
  Future<void> deleteLog(String id) async {
    _logs.removeWhere((l) => l.id == id);
  }
}
