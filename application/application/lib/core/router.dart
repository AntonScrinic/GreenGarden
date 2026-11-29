import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/plant.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/plants/screens/plant_detail_screen.dart';
import '../features/plants/screens/plant_form_screen.dart';
import '../features/plants/screens/plant_list_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/reminders/screens/reminders_screen.dart';
import '../features/watering/screens/watering_log_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/plant_detail_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authProvider, (_, next) => refresh.value++);
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, route) {
      final auth = ref.read(authProvider);
      final public =
          route.matchedLocation == '/login' ||
          route.matchedLocation == '/register';
      if (!auth.isAuthenticated && !public) return '/login';
      if (auth.isAuthenticated && public) return '/plants';
      return null;
    },
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/plants',
        builder: (context, state) => const PlantListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const PlantFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) => PlantDetailScreen(
              plantId: state.pathParameters['id'],
              plant: state.extra as Plant?,
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => Consumer(
                  builder: (context, ref, _) {
                    final extra = state.extra as Plant?;
                    if (extra != null) return PlantFormScreen(plant: extra);
                    return ref
                        .watch(plantDetailProvider(state.pathParameters['id']!))
                        .when(
                          data: (plant) => PlantFormScreen(plant: plant),
                          loading: () => const Scaffold(
                            body: Center(child: CircularProgressIndicator()),
                          ),
                          error: (error, _) => Scaffold(
                            appBar: AppBar(),
                            body: Center(child: Text(error.toString())),
                          ),
                        );
                  },
                ),
              ),
              GoRoute(
                path: 'watering',
                builder: (context, state) =>
                    WateringLogScreen(plantId: state.pathParameters['id']),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/reminders',
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
