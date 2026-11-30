import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'models/auth_model.dart';
import 'screens/auth_screen.dart';
import 'screens/plant_list_screen.dart';
import 'screens/plant_detail_screen.dart';
import 'screens/plant_form_screen.dart';
import 'screens/watering_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/app_shell.dart';

GoRouter createRouter(AuthModel auth) => GoRouter(
  initialLocation: auth.loggedIn ? '/plants' : '/login',
  refreshListenable: auth,
  redirect: (_, state) {
    final public =
        state.matchedLocation == '/login' ||
        state.matchedLocation == '/register';
    if (!auth.loggedIn && !public) return '/login';
    if (auth.loggedIn && public) return '/plants';
    return null;
  },
  errorBuilder: (_, state) =>
      const Scaffold(body: Center(child: Text('Страница не найдена'))),
  routes: [
    GoRoute(path: '/login', builder: (_, state) => const AuthScreen()),
    GoRoute(
      path: '/register',
      builder: (_, state) => const AuthScreen(register: true),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/plants',
              builder: (_, state) => const PlantListScreen(),
              routes: [
                GoRoute(
                  path: 'new',
                  builder: (_, state) => const PlantFormScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => PlantDetailScreen(
                    key: ValueKey('detail-${state.pathParameters['id']}'),
                    id: int.tryParse(state.pathParameters['id']!) ?? -1,
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (_, state) => PlantFormScreen(
                        key: ValueKey('form-${state.pathParameters['id']}'),
                        id: int.tryParse(state.pathParameters['id']!) ?? -1,
                      ),
                    ),
                    GoRoute(
                      path: 'watering',
                      builder: (_, state) => WateringScreen(
                        key: ValueKey('watering-${state.pathParameters['id']}'),
                        id: int.tryParse(state.pathParameters['id']!) ?? -1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/reminders',
              builder: (_, state) => const RemindersScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (_, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
