import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/plant_card.dart';

class PlantListScreen extends StatefulWidget {
  const PlantListScreen({super.key});
  @override
  State<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends State<PlantListScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<GardenModel>();
    final Widget body;
    if (model.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.error != null) {
      body = ErrorView(
        message: model.error!,
        onRetry: () => context.read<GardenModel>().load(),
      );
    } else if (model.plants.isEmpty) {
      body = const Center(child: Text('Растения не найдены'));
    } else {
      body = ListView.builder(
        key: const PageStorageKey('plants'),
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: model.plants.length + (model.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == model.plants.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: model.loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: () => context.read<GardenModel>().loadMore(),
                        child: const Text('Загрузить ещё'),
                      ),
              ),
            );
          }
          final plant = model.plants[index];
          return PlantCard(
            key: ValueKey(plant.id),
            plant: plant,
            needsWater: model.needsWater(plant),
            onTap: () => context.push('/plants/${plant.id}'),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои растения'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: model.isLoading
                ? null
                : () => context.read<GardenModel>().load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              enabled: !model.isLoading,
              onSubmitted: (value) =>
                  context.read<GardenModel>().load(search: value.trim()),
              decoration: InputDecoration(
                labelText: 'Поиск по имени или виду',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Искать',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: model.isLoading
                      ? null
                      : () => context.read<GardenModel>().load(
                          search: _search.text.trim(),
                        ),
                ),
              ),
            ),
          ),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить растение',
        onPressed: () => context.push('/plants/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
