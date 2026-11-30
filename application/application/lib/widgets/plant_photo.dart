import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'server_settings.dart';

class PlantPhoto extends StatelessWidget {
  const PlantPhoto({super.key, this.url, this.height = 160});
  final String? url;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: url == null || url!.isEmpty
        ? const Center(child: Icon(Icons.local_florist_outlined, size: 40))
        : Image.network(
            Uri.parse(context.watch<ServerSettings>().url)
                .resolve(url!)
                .toString(),
            fit: BoxFit.cover,
            errorBuilder: (_, error, stack) =>
                const Center(child: Icon(Icons.broken_image_outlined)),
          ),
  );
}
