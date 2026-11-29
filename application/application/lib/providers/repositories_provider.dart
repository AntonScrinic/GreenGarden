import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/remote_plant_repository.dart';
import '../data/remote/remote_reminder_repository.dart';
import '../data/remote/remote_watering_log_repository.dart';
import '../data/repositories/i_plant_repository.dart';
import '../data/repositories/i_reminder_repository.dart';
import '../data/repositories/i_watering_log_repository.dart';
import 'api_provider.dart';
import 'auth_provider.dart';

final plantRepositoryProvider = Provider<IPlantRepository>((ref) {
  ref.watch(authProvider.select((state) => state.session));
  return RemotePlantRepository(ref.watch(apiClientProvider));
});

final wateringLogRepositoryProvider = Provider<IWateringLogRepository>((ref) {
  ref.watch(authProvider.select((state) => state.session));
  return RemoteWateringLogRepository(ref.watch(apiClientProvider));
});

final reminderRepositoryProvider = Provider<IReminderRepository>((ref) {
  ref.watch(authProvider.select((state) => state.session));
  return RemoteReminderRepository(ref.watch(apiClientProvider));
});
