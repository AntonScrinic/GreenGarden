import '../models/plant.dart';
import '../repositories/i_plant_repository.dart';
import 'mock_data.dart';

class MockPlantRepository implements IPlantRepository {
  final List<Plant> _plants = List<Plant>.from(mockPlants);

  @override
  Future<List<Plant>> getPlants() async {
    return List<Plant>.unmodifiable(_plants);
  }

  @override
  Future<Plant> getPlant(String id) async {
    return _plants.firstWhere(
      (p) => p.id == id,
      orElse: () => throw StateError('Plant not found: $id'),
    );
  }

  @override
  Future<Plant> createPlant(Plant plant) async {
    final created = plant.id.isEmpty
        ? plant.copyWith(id: 'plant-${DateTime.now().millisecondsSinceEpoch}')
        : plant;
    _plants.add(created);
    return created;
  }

  @override
  Future<Plant> updatePlant(Plant plant) async {
    final index = _plants.indexWhere((p) => p.id == plant.id);
    if (index == -1) {
      throw StateError('Plant not found: ${plant.id}');
    }
    _plants[index] = plant;
    return plant;
  }

  @override
  Future<void> deletePlant(String id) async {
    _plants.removeWhere((p) => p.id == id);
  }
}
