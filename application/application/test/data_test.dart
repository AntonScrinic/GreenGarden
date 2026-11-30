import 'package:green_garden/models/auth_model.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:green_garden/data/auth_api.dart';
import 'package:green_garden/data/file_repository.dart';
import 'package:green_garden/data/http_api.dart';
import 'package:green_garden/data/http_plant_repository.dart';
import 'package:green_garden/data/http_watering_repository.dart';
import 'package:green_garden/data/http_reminder_repository.dart';
import 'package:green_garden/data/plant.dart';
import 'package:green_garden/data/reminder.dart';
import 'package:green_garden/data/result.dart';
import 'package:green_garden/data/token_store.dart';
import 'package:green_garden/models/garden_model.dart';

import 'test_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('login persists token; logout removes it', () async {
    final server = TestServer();
    final store = TokenStore();
    final auth = AuthApi(HttpApi('http://test', store, client: server.client));
    expect(await auth.login('anna@test.md', 'secret123'), isA<Ok<void>>());
    expect(await TokenStore().read(), 'jwt');
    await auth.logout();
    expect(await store.read(), isNull);
  });

  test('401 removes token, calls the root, and never refreshes', () async {
    final server = TestServer()..unauthorized = true;
    final store = TokenStore();
    await store.save('old');
    var expired = 0;
    final repo = HttpPlantRepository(
      HttpApi(
        'http://test',
        store,
        client: server.client,
        onUnauthorized: () => expired++,
      ),
    );
    expect(await repo.fetchAll(), isA<Err<List<Plant>>>());
    expect(expired, 1);
    expect(await store.read(), isNull);
    expect(server.requests.length, 1);
    expect(server.requests.single.headers['authorization'], 'Bearer old');
  });

  test(
    'HTTP errors are translated; bad JSON, offline and timeout return Err',
    () async {
      Future<Result<List<Plant>>> fetch(
        http.Client client, {
        Duration timeout = const Duration(seconds: 8),
      }) => HttpPlantRepository(
        HttpApi('http://test', TokenStore(), client: client, timeout: timeout),
      ).fetchAll();
      expect(
        (await fetch(
          MockClient(
            (_) async => http.Response('{"error":{"code":"EMAIL_TAKEN"}}', 409),
          ),
        ) as Err).msg,
        'Аккаунт с этим email уже существует',
      );
      expect(
        (await fetch(
          MockClient((_) async => http.Response('<html>', 200)),
        ) as Err).msg,
        'Ответ не тот, что обещан',
      );
      expect(
        (await fetch(
          MockClient((_) async => http.Response('{"items":"bad"}', 200)),
        ) as Err).msg,
        'Ответ не тот, что обещан',
      );
      expect(
        (await fetch(
          MockClient((_) async => throw http.ClientException('offline')),
        ) as Err).msg,
        'Нет сети — повторите попытку',
      );
      final gate = Completer<http.Response>();
      expect(
        (await fetch(
          MockClient((_) => gate.future),
          timeout: const Duration(milliseconds: 5),
        )) as Err,
        isA<Err>().having((e) => e.msg, 'message', 'Сервер не отвечает'),
      );
      gate.complete(http.Response('{"items":[]}', 200));
    },
  );

  test('search and pagination are server query parameters; delete accepts empty 204', () async {
    final server = TestServer();
    final repo = HttpPlantRepository(
      HttpApi('http://test', TokenStore(), client: server.client),
    );
    expect(
      (await repo.fetchAll()) as Ok,
      isA<Ok>().having((r) => (r.value as List).length, 'page', 20),
    );
    expect(((await repo.fetchAll(page: 2)) as Ok).value.length, 3);
    expect(
      ((await repo.fetchAll(search: 'Растение 23')) as Ok).value.single.id,
      23,
    );
    expect(await repo.delete(1), isA<Ok<void>>());
    expect(server.requests.last.method, 'DELETE');
  });

  test('model exposes read-only lists; mutations notify all listeners; summary ignores search', () async {
    final server = TestServer();
    final api = HttpApi('http://test', TokenStore(), client: server.client);
    final model = GardenModel(
      HttpPlantRepository(api),
      HttpWateringRepository(api),
      HttpReminderRepository(api),
      HttpFileRepository(api),
    );
    addTearDown(model.dispose);
    var changes = 0;
    model.addListener(() => changes++);
    await model.load();
    expect(model.plants.length, 20);
    expect(() => model.plants.clear(), throwsUnsupportedError);
    await Future.wait([model.loadMore(), model.loadMore()]);
    expect(model.plants.length, 23);
    await model.load(search: 'Растение 23');
    await model.loadSummary();
    expect(model.plants.length, 1);
    expect(model.totalPlants, 23);
    await model.loadDetail(23);
    expect(model.needsWater(model.selectedPlant!), true);
    expect(await model.addWatering(23, 'Полито'), isNull);
    expect(model.needsWater(model.selectedPlant!), false);
    expect(
      await model.saveReminder(
        Reminder(plantId: 23, type: 'watering', dueDate: DateTime.now()),
      ),
      isNull,
    );
    final reminder = model.reminders.single;
    expect(model.activeReminders, 1);
    expect(await model.saveReminder(reminder.toggle()), isNull);
    expect(model.activeReminders, 0);
    final before = changes;
    expect(
      await model.savePlant(
        const Plant(name: 'Новое растение', wateringIntervalDays: 7),
      ),
      isNull,
    );
    expect(changes, greaterThan(before));
    expect(model.totalPlants, 24);
  });

  test('network failure shows error; retry keeps search; failed mutation preserves data', () async {
    final server = TestServer();
    final api = HttpApi('http://test', TokenStore(), client: server.client);
    final model = GardenModel(
      HttpPlantRepository(api),
      HttpWateringRepository(api),
      HttpReminderRepository(api),
      HttpFileRepository(api),
    );
    addTearDown(model.dispose);
    await model.load(search: 'Растение 23');
    server.offline = true;
    expect(
      await model.savePlant(
        const Plant(name: 'Не сохранено', wateringIntervalDays: 1),
      ),
      isNotNull,
    );
    expect(model.plants.single.id, 23);
    await model.load();
    expect(model.error, isNotNull);
    expect(model.isLoading, false);
    server.offline = false;
    await model.load();
    expect(model.error, isNull);
    expect(model.plants.single.id, 23);
    expect(
      server.requests
          .where((r) => r.url.path == '/plants' && r.method == 'GET')
          .last
          .url
          .queryParameters['search'],
      'Растение 23',
    );
  });
  test('late profile response from a previous session is ignored', () async {
    final started = Completer<void>();
    final response = Completer<http.Response>();
    final api = HttpApi(
      'http://test',
      TokenStore(),
      client: MockClient((request) {
        if (request.url.path == '/me') {
          started.complete();
          return response.future;
        }
        return Future.value(http.Response('{"token":"new-token"}', 200));
      }),
    );
    final model = AuthModel(AuthApi(api), loggedIn: true);
    addTearDown(model.dispose);
    final pending = model.loadProfile();
    await started.future;
    model.expire();
    expect(await model.submit('new@test.md', 'secret123'), isNull);
    response.complete(
      http.Response(
        '{"id":1,"name":"Previous user","email":"old@test.md"}',
        200,
      ),
    );
    await pending;
    expect(model.loggedIn, true);
    expect(model.user, isNull);
  });
}
