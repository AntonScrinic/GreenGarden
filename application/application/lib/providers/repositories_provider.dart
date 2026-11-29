import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mock/mock_plant_repository.dart';
import '../data/mock/mock_reminder_repository.dart';
import '../data/mock/mock_watering_log_repository.dart';
import '../data/repositories/i_plant_repository.dart';
import '../data/repositories/i_reminder_repository.dart';
import '../data/repositories/i_watering_log_repository.dart';

final plantRepositoryProvider = Provider<IPlantRepository>((ref) {
  return MockPlantRepository();
});

final wateringLogRepositoryProvider = Provider<IWateringLogRepository>((ref) {
  return MockWateringLogRepository();
});

final reminderRepositoryProvider = Provider<IReminderRepository>((ref) {
  return MockReminderRepository();
});
