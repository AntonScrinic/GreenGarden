import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:green_garden/data/http_api.dart';
import 'package:green_garden/data/token_store.dart';
import 'package:green_garden/main.dart';

import 'test_server.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<void> login(WidgetTester tester, TestServer server) async {
    await tester.pumpWidget(
      GreenGardenApp(
        api: HttpApi('http://test', TokenStore(), client: server.client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'anna@test.md');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
    await tester.pumpAndSettle();
  }

  testWidgets('login validates locally and keeps navigation bar outside auth', (
    tester,
  ) async {
    final server = TestServer();
    await tester.pumpWidget(
      GreenGardenApp(
        api: HttpApi('http://test', TokenStore(), client: server.client),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Введите корректный email'), findsOneWidget);
    expect(find.text('Минимум 6 символов'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets(
    'search is remote; tabs preserve it; profile shows total, logout needs confirmation',
    (tester) async {
      final server = TestServer();
      await login(tester, server);
      expect(find.byType(NavigationBar), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Растение 23');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Растение 23'), findsWidgets);
      expect(find.text('Растение 1'), findsNothing);
      await tester.tap(find.text('Профиль'));
      await tester.pumpAndSettle();
      expect(find.text('Анна'), findsOneWidget);
      expect(find.text('23'), findsOneWidget);
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(await TokenStore().read(), 'jwt');
      await tester.tap(find.text('Растения'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Растение 23',
      );
      await tester.tap(find.text('Профиль'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подтвердить'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(await TokenStore().read(), isNull);
    },
  );

  testWidgets(
    'saved token restores login; 401 clears it and redirects without refresh',
    (tester) async {
      final server = TestServer();
      await TokenStore().save('saved');
      await tester.pumpWidget(
        GreenGardenApp(
          api: HttpApi('http://test', TokenStore(), client: server.client),
          loggedIn: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Мои растения'), findsOneWidget);
      server.unauthorized = true;
      await tester.tap(find.byTooltip('Обновить'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Войти'), findsOneWidget);
      expect(await TokenStore().read(), isNull);
      expect(server.requests.any((r) => r.url.path.contains('refresh')), false);
    },
  );

  testWidgets(
    'direct edit URL works without extra; form validates and updates all consumers',
    (tester) async {
      final server = TestServer();
      await login(tester, server);
      final context = tester.element(find.text('Мои растения'));
      GoRouter.of(context).go('/plants/23/edit');
      await tester.pumpAndSettle();
      expect(find.text('Редактирование'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), '');
      await tester.enterText(find.byType(TextFormField).at(2), '0');
      await tester.ensureVisible(find.text('Сохранить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Введите название'), findsOneWidget);
      expect(find.text('Интервал — минимум 1 день'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Обновлённое растение',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '3');
      await tester.ensureVisible(find.text('Сохранить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(
        server.plants.firstWhere((p) => p['id'] == 23)['name'],
        'Обновлённое растение',
      );
      expect(find.text('Обновлённое растение'), findsWidgets);
    },
  );

  testWidgets('offline shows retry and restoring connection returns data', (
    tester,
  ) async {
    final server = TestServer();
    await login(tester, server);
    server.offline = true;
    await tester.tap(find.byTooltip('Обновить'));
    await tester.pumpAndSettle();
    expect(find.text('Нет сети — повторите попытку'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    server.offline = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Повторить'), findsNothing);
    expect(find.text('Растение 1'), findsOneWidget);
  });
  testWidgets(
    'changing ID in the same route reloads detail, form and journal',
    (tester) async {
      final server = TestServer();
      await login(tester, server);
      final router = GoRouter.of(tester.element(find.text('Мои растения')));
      for (final suffix in ['', '/edit', '/watering']) {
        router.go('/plants/22$suffix');
        await tester.pumpAndSettle();
        router.go('/plants/23$suffix');
        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        if (suffix == '/edit') {
          expect(
            tester
                .widget<TextFormField>(find.byType(TextFormField).first)
                .controller!
                .text,
            'Растение 23',
          );
        } else if (suffix.isEmpty) {
          expect(find.text('Растение 23'), findsOneWidget);
        }
        expect(server.requests.any((r) => r.url.path == '/plants/23'), true);
      }
    },
  );
}
