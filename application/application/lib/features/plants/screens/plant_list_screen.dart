import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants.dart';
import '../../../data/mock/mock_data.dart';
import '../../../data/models/plant.dart';
import '../widgets/plant_card.dart';

class PlantListScreen extends StatefulWidget {
  const PlantListScreen({super.key});

  @override
  State<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends State<PlantListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Статический расчёт для L2 по mock-данным (в L4 переедет в Notifier)
  bool _needsWater(Plant plant) {
    final logs = mockWateringLogs.where((l) => l.plantId == plant.id).toList();
    if (logs.isEmpty) return true;
    logs.sort((a, b) => b.date.compareTo(a.date));
    final nextWatering =
        logs.first.date.add(Duration(days: plant.wateringIntervalDays));
    return DateTime.now().isAfter(nextWatering);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.myPlants),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: AppStrings.reminders,
            onPressed: () => context.push('/reminders'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: AppStrings.profile,
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: AppStrings.search,
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: mockPlants.length,
              itemBuilder: (context, index) {
                final plant = mockPlants[index];
                return PlantCard(
                  plant: plant,
                  needsWater: _needsWater(plant),
                  onTap: () => context.push('/plants/${plant.id}', extra: plant),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/plants/new'),
        tooltip: AppStrings.newPlant,
        child: const Icon(Icons.add),
      ),
    );
  }
}
