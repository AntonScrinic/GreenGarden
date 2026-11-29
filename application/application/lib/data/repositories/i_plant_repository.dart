import '../models/plant.dart';

abstract class IPlantRepository {
  Future<List<Plant>> getPlants();
  Future<Plant> getPlant(String id);
  Future<Plant> createPlant(Plant plant);
  Future<Plant> updatePlant(Plant plant);
  Future<void> deletePlant(String id);
}
