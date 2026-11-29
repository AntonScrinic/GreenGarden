import 'package:go_router/go_router.dart';
import '../data/mock/mock_data.dart';
import '../data/models/plant.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/plants/screens/plant_detail_screen.dart';
import '../features/plants/screens/plant_form_screen.dart';
import '../features/plants/screens/plant_list_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/reminders/screens/reminders_screen.dart';
import '../features/watering/screens/watering_log_screen.dart';

Plant? _findMockPlant(String? id) {
  if (id == null) return null;
  final matches = mockPlants.where((p) => p.id == id);
  return matches.isNotEmpty ? matches.first : null;
}

final appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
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
          builder: (context, state) {
            final plant = state.extra as Plant? ??
                _findMockPlant(state.pathParameters['id']);
            return PlantDetailScreen(plant: plant);
          },
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) {
                final plant = state.extra as Plant? ??
                    _findMockPlant(state.pathParameters['id']);
                return PlantFormScreen(plant: plant);
              },
            ),
            GoRoute(
              path: 'watering',
              builder: (context, state) => WateringLogScreen(
                plantId: state.pathParameters['id'],
              ),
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
