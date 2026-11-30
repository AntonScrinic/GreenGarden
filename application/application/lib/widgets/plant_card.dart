import 'package:flutter/material.dart';

import '../data/plant.dart';
import 'plant_photo.dart';

class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.needsWater,
    required this.onTap,
  });
  final Plant plant;
  final bool needsWater;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: SizedBox(
        width: 48,
        child: PlantPhoto(url: plant.photoUrl, height: 48),
      ),
      title: Text(plant.name),
      subtitle: Text(
        [
          if (plant.species.isNotEmpty) plant.species,
          needsWater ? 'Пора поливать' : 'Полито',
        ].join(' · '),
      ),
      trailing: Icon(needsWater ? Icons.water_drop_outlined : Icons.check),
      onTap: onTap,
    ),
  );
}
