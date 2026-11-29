import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/plant.dart';
import 'repositories_provider.dart';

final plantDetailProvider = FutureProvider.family<Plant, String>((ref, id) {
  return ref.watch(plantRepositoryProvider).getPlant(id);
});
