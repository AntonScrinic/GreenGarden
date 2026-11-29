import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_exception.dart';
import '../data/models/watering_log.dart';
import 'repositories_provider.dart';

final allWateringLogsProvider = FutureProvider<List<WateringLog>>((ref) {
  return ref.watch(wateringLogRepositoryProvider).getLogs();
});

class WateringLogNotifier extends AsyncNotifier<List<WateringLog>> {
  WateringLogNotifier(this.plantId);

  final String plantId;

  @override
  Future<List<WateringLog>> build() {
    return ref.watch(wateringLogRepositoryProvider).getLogs(plantId: plantId);
  }

  Future<void> addLog({String? note}) async {
    try {
      final log = WateringLog(
        id: '',
        plantId: plantId,
        date: DateTime.now(),
        note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
      );
      await ref.read(wateringLogRepositoryProvider).addLog(log);
      ref.invalidateSelf();
      ref.invalidate(allWateringLogsProvider);
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<WateringLog>>(failure, stack);
      throw failure;
    }
  }

  Future<void> deleteLog(String id) async {
    try {
      await ref.read(wateringLogRepositoryProvider).deleteLog(id);
      ref.invalidateSelf();
      ref.invalidate(allWateringLogsProvider);
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<WateringLog>>(failure, stack);
      throw failure;
    }
  }
}

final wateringLogProvider =
    AsyncNotifierProvider.family<
      WateringLogNotifier,
      List<WateringLog>,
      String
    >(WateringLogNotifier.new);
