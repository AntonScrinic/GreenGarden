import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: shell.currentIndex,
      onDestinationSelected: shell.goBranch,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.local_florist_outlined),
          label: 'Растения',
        ),
        NavigationDestination(
          icon: Consumer<GardenModel>(
            builder: (_, model, child) => Badge(
              isLabelVisible: model.activeReminders > 0,
              label: Text('${model.activeReminders}'),
              child: child!,
            ),
            child: const Icon(Icons.notifications_outlined),
          ),
          label: 'Напоминания',
        ),
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Профиль',
        ),
      ],
    ),
  );
}
