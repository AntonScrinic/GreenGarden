import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../data/models/plant.dart';

class PlantCard extends StatelessWidget {
  final Plant plant;
  final bool needsWater;
  final VoidCallback? onTap;

  const PlantCard({
    super.key,
    required this.plant,
    required this.needsWater,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () {},
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Photo placeholder
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: plant.photoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          plant.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.local_florist_rounded,
                            size: 32,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.local_florist_rounded,
                        size: 32,
                        color: cs.onPrimaryContainer,
                      ),
              ),
              const SizedBox(width: 16),

              // Plant info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plant.name,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      plant.species,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Every ${plant.wateringIntervalDays} days',
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Status chip
              Chip(
                label: Text(
                  needsWater ? AppStrings.needsWater : AppStrings.watered,
                  style: tt.labelSmall?.copyWith(
                    color: needsWater
                        ? cs.onErrorContainer
                        : cs.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor:
                    needsWater ? cs.errorContainer : cs.secondaryContainer,
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
