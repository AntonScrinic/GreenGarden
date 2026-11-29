import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_exception.dart';
import '../data/models/plant.dart';
import '../data/models/watering_log.dart';
import 'plant_detail_provider.dart';
import 'repositories_provider.dart';
import 'watering_log_provider.dart';

class PlantsNotifier extends AsyncNotifier<List<Plant>> {
  static const pageSize = 20;
  String _search = '';
  int _page = 1;
  int _generation = 0;
  bool hasMore = false;
  bool loadingMore = false;

  void search(String value) {
    if (_search == value) return;
    _search = value;
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    if (loadingMore || !hasMore || state.isLoading || state.hasError) return;
    final generation = _generation;
    loadingMore = true;
    state = AsyncData([...state.value ?? []]);
    try {
      final items = await ref
          .read(plantRepositoryProvider)
          .getPlants(page: _page + 1, limit: pageSize, search: _search);
      if (!ref.mounted || generation != _generation) return;
      _page++;
      hasMore = items.length == pageSize;
      loadingMore = false;
      final merged = {
        for (final p in [...state.value ?? <Plant>[], ...items]) p.id: p,
      };
      state = AsyncData(merged.values.toList());
    } catch (error, stack) {
      if (ref.mounted && generation == _generation) {
        loadingMore = false;
        state = AsyncError<List<Plant>>(AppException.from(error), stack);
      }
    }
  }

  @override
  Future<List<Plant>> build() async {
    _generation++;
    _page = 1;
    loadingMore = false;
    final items = await ref
        .watch(plantRepositoryProvider)
        .getPlants(limit: pageSize, search: _search);
    hasMore = items.length == pageSize;
    return items;
  }

  Future<void> createPlant(Plant plant) async {
    try {
      final created = await ref
          .read(plantRepositoryProvider)
          .createPlant(plant);
      ref.invalidateSelf();
      ref.invalidate(plantDetailProvider(created.id));
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Plant>>(failure, stack);
      throw failure;
    }
  }

  Future<void> updatePlant(Plant plant) async {
    try {
      final updated = await ref
          .read(plantRepositoryProvider)
          .updatePlant(plant);
      ref.invalidateSelf();
      ref.invalidate(plantDetailProvider(updated.id));
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Plant>>(failure, stack);
      throw failure;
    }
  }

  Future<void> deletePlant(String id) async {
    try {
      await ref.read(plantRepositoryProvider).deletePlant(id);
      ref.invalidateSelf();
      ref.invalidate(allWateringLogsProvider);
      ref.invalidate(plantDetailProvider(id));
    } catch (error, stack) {
      final failure = AppException.from(error);
      state = AsyncError<List<Plant>>(failure, stack);
      throw failure;
    }
  }

  /// Returns true if the plant has no watering logs or its next due date has passed.
  bool isNeedsWater(Plant plant, List<WateringLog> logs) {
    final plantLogs = logs.where((l) => l.plantId == plant.id).toList();
    if (plantLogs.isEmpty) return true;
    plantLogs.sort((a, b) => b.date.compareTo(a.date));
    final nextWatering = plantLogs.first.date.add(
      Duration(days: plant.wateringIntervalDays),
    );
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
