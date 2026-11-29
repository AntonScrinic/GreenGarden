import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../providers/plants_provider.dart';
import '../widgets/plant_card.dart';

class PlantListScreen extends ConsumerStatefulWidget {
  const PlantListScreen({super.key});

  @override
  ConsumerState<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends ConsumerState<PlantListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plantsAsync = ref.watch(plantsProvider);
    final notifier = ref.read(plantsProvider.notifier);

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
              onChanged: (value) {
                setState(() => _query = value.trim());
                _searchDebounce?.cancel();
                _searchDebounce = Timer(
                  const Duration(milliseconds: 350),
                  () => ref.read(plantsProvider.notifier).search(_query),
                );
              },
              decoration: InputDecoration(
                hintText: AppStrings.search,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchDebounce?.cancel();
                          setState(() => _query = '');
                          notifier.search('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: plantsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Failed to load plants: $error'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(plantsProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (plants) {
                final filtered = plants;

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isEmpty
                          ? 'No plants yet. Tap + to add one!'
                          : 'No plants match "$_query"',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: filtered.length + (notifier.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == filtered.length) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: notifier.loadingMore
                              ? const CircularProgressIndicator()
                              : OutlinedButton(
                                  onPressed: notifier.loadMore,
                                  child: const Text('Load more'),
                                ),
                        ),
                      );
                    }
                    final plant = filtered[index];
                    final needsWater = ref.watch(
                      plantNeedsWaterProvider(plant),
                    );
                    return PlantCard(
                      plant: plant,
                      needsWater: needsWater,
                      onTap: () =>
                          context.push('/plants/${plant.id}', extra: plant),
                    );
                  },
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
