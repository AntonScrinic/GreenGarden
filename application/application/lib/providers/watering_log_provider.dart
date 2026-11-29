import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    final log = WateringLog(
      id: '',
      plantId: plantId,
      date: DateTime.now(),
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
    );
    final created = await ref.read(wateringLogRepositoryProvider).addLog(log);
    final current = state.value ?? [];
    state = AsyncData([created, ...current]);
    ref.invalidate(allWateringLogsProvider);
  }

  Future<void> deleteLog(String id) async {
    await ref.read(wateringLogRepositoryProvider).deleteLog(id);
    final current = state.value ?? [];
    state = AsyncData(current.where((l) => l.id != id).toList());
    ref.invalidate(allWateringLogsProvider);
  }
}

final wateringLogProvider =
    AsyncNotifierProvider.family<WateringLogNotifier, List<WateringLog>, String>(
  WateringLogNotifier.new,
);
