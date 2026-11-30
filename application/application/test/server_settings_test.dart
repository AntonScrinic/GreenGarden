import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:green_garden/data/http_api.dart';
import 'package:green_garden/data/auth_api.dart';
import 'package:green_garden/data/result.dart';
import 'package:green_garden/data/token_store.dart';
import 'package:green_garden/main.dart';
import 'package:green_garden/widgets/server_settings.dart';

import 'test_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('address validation', () {
    expect(normalizeServer(' 192.168.1.10:8080/ '), 'http://192.168.1.10:8080');
    for (final value in [
      '',
      'http://',
      'ftp://host',
      'http://a/path',
      'http://user:pass@host',
      'http://host:99999',
      'http://host?x=1',
    ]) {
      expect(normalizeServer(value), isNull, reason: value);
    }
  });
  testWidgets('login settings validate and persist server address', (
    tester,
  ) async {
    final server = TestServer();
    await tester.pumpWidget(
      GreenGardenApp(
        api: HttpApi('http://test', TokenStore(), client: server.client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Адрес сервера'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'http://bad/path');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Введите корректный адрес сервера'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '192.168.1.7:8080');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString('backend_url'),
      'http://192.168.1.7:8080',
    );
    await tester.tap(find.byTooltip('Адрес сервера'));
    await tester.pumpAndSettle();
    expect(find.text('http://192.168.1.7:8080'), findsOneWidget);
  });
  testWidgets('changing address in profile signs out and clears token', (
    tester,
  ) async {
    final server = TestServer();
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
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Адрес сервера'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).last,
      'http://new-server:8080',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(await TokenStore().read(), isNull);
    expect(
      (await SharedPreferences.getInstance()).getString('backend_url'),
      'http://new-server:8080',
    );
  });
  testWidgets(
    'repeated server changes dispose dialogs without Provider errors',
    (tester) async {
      final server = TestServer();
      await tester.pumpWidget(
        GreenGardenApp(
          api: HttpApi('http://test', TokenStore(), client: server.client),
        ),
      );
      await tester.pumpAndSettle();
      for (final address in ['192.168.1.8:8080', '192.168.1.9:8080']) {
        await tester.tap(find.byTooltip('Адрес сервера'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, address);
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Войти'), findsOneWidget);
      }
      expect(
        (await SharedPreferences.getInstance()).getString('backend_url'),
        'http://192.168.1.9:8080',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test('late login response cannot save token', () async {
    final response = Completer<http.Response>();
    final api = HttpApi(
      'http://old',
      TokenStore(),
      client: MockClient((_) => response.future),
    );
    final pending = AuthApi(api).login('a@example.com', 'secret');
    await Future<void>.delayed(Duration.zero);
    api.active = false;
    response.complete(http.Response('{"token":"old-token"}', 200));
    expect(await pending, isA<Err<void>>());
    expect(await TokenStore().read(), isNull);
  });
}
