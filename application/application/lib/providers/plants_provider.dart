import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/plant.dart';
import '../data/models/watering_log.dart';
import 'plant_detail_provider.dart';
import 'repositories_provider.dart';
import 'watering_log_provider.dart';

class PlantsNotifier extends AsyncNotifier<List<Plant>> {
  @override
  Future<List<Plant>> build() async {
    return ref.watch(plantRepositoryProvider).getPlants();
  }

  Future<void> createPlant(Plant plant) async {
    final created = await ref.read(plantRepositoryProvider).createPlant(plant);
    final current = state.value ?? [];
    state = AsyncData([...current, created]);
  }

  Future<void> updatePlant(Plant plant) async {
    final updated = await ref.read(plantRepositoryProvider).updatePlant(plant);
    final current = state.value ?? [];
    state = AsyncData([
      for (final item in current) item.id == updated.id ? updated : item,
    ]);
    ref.invalidate(plantDetailProvider(updated.id));
  }

  Future<void> deletePlant(String id) async {
    await ref.read(plantRepositoryProvider).deletePlant(id);
    final current = state.value ?? [];
    state = AsyncData(current.where((p) => p.id != id).toList());
    ref.invalidate(plantDetailProvider(id));
  }

  /// Returns true if the plant has no watering logs or its next due date has passed.
  bool isNeedsWater(Plant plant, List<WateringLog> logs) {
    final plantLogs = logs.where((l) => l.plantId == plant.id).toList();
    if (plantLogs.isEmpty) return true;
    plantLogs.sort((a, b) => b.date.compareTo(a.date));
    final nextWatering =
        plantLogs.first.date.add(Duration(days: plant.wateringIntervalDays));
    return DateTime.now().isAfter(nextWatering);
  }
}

final plantsProvider = AsyncNotifierProvider<PlantsNotifier, List<Plant>>(
  PlantsNotifier.new,
);

final plantNeedsWaterProvider = Provider.family<bool, Plant>((ref, plant) {
  final logs = ref.watch(allWateringLogsProvider).value ?? [];
  return ref.read(plantsProvider.notifier).isNeedsWater(plant, logs);
});
