import 'package:flutter/material.dart';
import 'package:green_garden/main.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:green_garden/data/cached_plant_repository.dart';
import 'package:green_garden/data/cached_watering_repository.dart';
import 'package:green_garden/data/http_api.dart';
import 'package:green_garden/data/http_plant_repository.dart';
import 'package:green_garden/data/http_watering_repository.dart';
import 'package:green_garden/data/http_reminder_repository.dart';
import 'package:green_garden/data/file_repository.dart';
import 'package:green_garden/data/local/local_db.dart';
import 'package:green_garden/data/local/cache_access.dart';
import 'package:green_garden/data/plant.dart';
import 'package:green_garden/data/watering_log.dart';
import 'package:green_garden/data/result.dart';
import 'package:green_garden/data/token_store.dart';
import 'package:green_garden/models/garden_model.dart';

import 'test_server.dart';

String tokenFor(String user) =>
    'e30.${base64Url.encode(utf8.encode(jsonEncode({'sub': user}))).replaceAll('=', '')}.signature';

// SQLite performs real file IO; allow it to complete outside the widget fake clock.
Future<void> settleDatabase(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) return;
    }
  }
  fail('Database-backed screen did not finish loading');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory temp;
  late LocalDb db;
  late TestServer server;
  late TokenStore tokens;
  late HttpApi api;
  late CacheStatus status;
  late CacheAccess cache;
  late CachedPlantRepository plants;
  late CachedWateringRepository logs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('garden-cache-test-');
    db = LocalDb(
      factory: databaseFactoryFfiNoIsolate,
      filePath: '${temp.path}/cache.db',
    );
    server = TestServer();
    tokens = TokenStore();
    await tokens.save(tokenFor('1'));
    api = HttpApi('http://test', tokens, client: server.client);
    status = CacheStatus();
    cache = CacheAccess(db, tokens, api.baseUrl, status);
    plants = CachedPlantRepository(HttpPlantRepository(api), cache);
    logs = CachedWateringRepository(HttpWateringRepository(api), cache);
  });
  tearDown(() async {
    await db.close();
    status.dispose();
    await temp.delete(recursive: true);
  });

  test('SQLite keeps pages, detail, search and watering after closing and reopening', () async {
    await plants.fetchAll();
    await plants.fetchAll(page: 2);
    await plants.fetchById(23);
    await plants.count();
    await logs.create(
      WateringLog(
        plantId: 23,
        date: DateTime.utc(2026, 11, 30),
        note: 'Полито',
      ),
    );
    await logs.fetchAll();
    await db.close();
    // A new database object simulates an application restart.
    db = LocalDb(
      factory: databaseFactoryFfiNoIsolate,
      filePath: '${temp.path}/cache.db',
    );
    cache = CacheAccess(db, tokens, api.baseUrl, status);
    plants = CachedPlantRepository(HttpPlantRepository(api), cache);
    logs = CachedWateringRepository(HttpWateringRepository(api), cache);
    server.offline = true;
    expect(((await plants.fetchAll()) as Ok).value.length, 20);
    expect(((await plants.fetchAll(page: 2)) as Ok).value.length, 3);
    expect(((await plants.fetchById(23)) as Ok<Plant>).value.id, 23);
    expect(((await plants.count()) as Ok).value, 23);
    expect(
      ((await plants.fetchAll(search: 'Растение 23')) as Ok).value.single.id,
      23,
    );
    expect(
      ((await logs.fetchAll(plantId: 23)) as Ok).value.single.note,
      'Полито',
    );
    expect(status.offline, true);
  });

  test('empty cached collection differs from a cache miss', () async {
    server.offline = true;
    expect(await plants.fetchAll(), isA<Err<List<Plant>>>());
    expect(await logs.fetchAll(), isA<Err<List<WateringLog>>>());
    server.offline = false;
    server.plants.clear();
    await plants.fetchAll();
    await logs.fetchAll();
    server.offline = true;
    expect(((await plants.fetchAll()) as Ok).value, isEmpty);
    expect(((await logs.fetchAll()) as Ok).value, isEmpty);
  });

  test(
    'another account, another backend and logout cannot read a previous cache',
    () async {
      await plants.fetchAll();
      server.offline = true;
      await tokens.save(tokenFor('2'));
      expect(await plants.fetchAll(), isA<Err<List<Plant>>>());
      await tokens.save(tokenFor('1'));
      final other = CacheAccess(db, tokens, 'http://other', status);
      expect(
        await CachedPlantRepository(HttpPlantRepository(api), other).fetchAll(),
        isA<Err<List<Plant>>>(),
      );
      await tokens.clear();
      expect(await plants.fetchAll(), isA<Err<List<Plant>>>());
      await tokens.save(tokenFor('1'));
      expect(await plants.fetchAll(), isA<Ok<List<Plant>>>());
    },
  );

  test('401, 404 and server errors never fall back to saved data', () async {
    await plants.fetchAll();
    await plants.fetchById(1);
    server.unauthorized = true;
    expect(
      (await plants.fetchAll()) as Err,
      isA<Err>().having((e) => e.kind, 'kind', FailureKind.unauthorized),
    );
    expect(await tokens.read(), isNull);
    server.unauthorized = false;
    await tokens.save(tokenFor('1'));
    server.plants.removeWhere((p) => p['id'] == 1);
    expect(
      (await plants.fetchById(1)) as Err,
      isA<Err>().having((e) => e.kind, 'kind', FailureKind.notFound),
    );
    final failing = HttpApi(
      'http://test',
      tokens,
      client: MockClient(
        (_) async => http.Response('{"error":{"code":"SERVER_ERROR"}}', 500),
      ),
    );
    expect(
      await CachedPlantRepository(
        HttpPlantRepository(failing),
        cache,
      ).fetchAll(),
      isA<Err<List<Plant>>>(),
    );
  });

  test('only successful remote mutations update SQLite; deletion removes related logs', () async {
    await plants.fetchAll();
    await plants.count();
    await logs.fetchAll();
    final created = ((await plants.create(
      const Plant(name: 'Алоэ', wateringIntervalDays: 10),
    )) as Ok<Plant>).value;
    expect(
      await plants.update(
        Plant(id: created.id, name: 'Новое имя', wateringIntervalDays: 3),
      ),
      isA<Ok<Plant>>(),
    );
    final log = ((await logs.create(
      WateringLog(plantId: created.id, date: DateTime.now()),
    )) as Ok<WateringLog>).value;
    server.offline = true;
    expect(
      ((await plants.fetchById(created.id)) as Ok<Plant>).value.name,
      'Новое имя',
    );
    expect(((await plants.count()) as Ok).value, 24);
    expect(
      await plants.create(
        const Plant(name: 'Не сохранено', wateringIntervalDays: 1),
      ),
      isA<Err<Plant>>(),
    );
    expect(await logs.delete(log.id), isA<Err<void>>());
    expect(((await logs.fetchAll(plantId: created.id)) as Ok).value.length, 1);
    server.offline = false;
    expect(await plants.delete(created.id), isA<Ok<void>>());
    server.offline = true;
    expect(await plants.fetchById(created.id), isA<Err<Plant>>());
    expect(
      ((await logs.fetchAll()) as Ok).value.where(
        (l) => l.plantId == created.id,
      ),
      isEmpty,
    );
  });

  test(
    'going online replaces saved logs and clears the offline indication',
    () async {
      await logs.fetchAll();
      server.offline = true;
      await logs.fetchAll();
      expect(status.offline, true);
      server.offline = false;
      server.logs.add({
        'id': 5,
        'plantId': 1,
        'date': DateTime.now().toUtc().toIso8601String(),
        'note': null,
      });
      await logs.fetchAll();
      expect(status.offline, false);
      server.logs.clear();
      await logs.fetchAll();
      server.offline = true;
      expect(((await logs.fetchAll()) as Ok).value, isEmpty);
    },
  );

  test(
    'offline model opens plant and journal even when reminders cannot load',
    () async {
      final model = GardenModel(
        plants,
        logs,
        HttpReminderRepository(api),
        HttpFileRepository(api),
      );
      addTearDown(model.dispose);
      await model.load();
      await model.loadDetail(1);
      await model.addWatering(1, 'Полито');
      server.offline = true;
      await model.load();
      expect(model.error, isNull);
      await model.loadDetail(1);
      expect(model.detailError, isNull);
      expect(model.selectedPlant!.id, 1);
      expect(model.detailLogs.single.note, 'Полито');
      expect(model.detailRemindersError, isNotNull);
      expect(model.needsWater(model.selectedPlant!), false);
    },
  );

  test(
    'watering status uses the most recent log and watering interval',
    () async {
      final model = GardenModel(
        plants,
        logs,
        HttpReminderRepository(api),
        HttpFileRepository(api),
      );
      addTearDown(model.dispose);
      final now = DateTime.now();
      server.logs.addAll([
        {
          'id': 1,
          'plantId': 1,
          'date': now
              .subtract(const Duration(days: 15))
              .toUtc()
              .toIso8601String(),
          'note': null,
        },
        {
          'id': 2,
          'plantId': 1,
          'date': now
              .subtract(const Duration(days: 1))
              .toUtc()
              .toIso8601String(),
          'note': null,
        },
        {
          'id': 3,
          'plantId': 2,
          'date': now
              .subtract(const Duration(days: 8))
              .toUtc()
              .toIso8601String(),
          'note': null,
        },
      ]);
      await model.load();
      expect(model.needsWater(model.plants[0]), false);
      expect(model.needsWater(model.plants[1]), true);
      expect(model.needsWater(model.plants[2]), true);
    },
  );
  testWidgets(
    'offline app shows saved plants and journal with a visible cache notice',
    (tester) async {
      await tester.runAsync(() async {
        server.logs.add({
          'id': 1,
          'plantId': 1,
          'date': DateTime.now().toUtc().toIso8601String(),
          'note': 'Кэшированный полив',
        });
        await plants.fetchAll();
        await plants.fetchById(1);
        await logs.fetchAll();
      });
      server.offline = true;
      await tester.pumpWidget(
        GreenGardenApp(api: api, loggedIn: true, localDb: db),
      );
      await settleDatabase(tester);
      expect(
        find.text('Нет связи: сохранённые данные. Для изменений нужен сервер.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Растение 1'));
      await settleDatabase(tester);
      expect(find.text('Растение 1'), findsOneWidget);
      await tester.ensureVisible(find.text('Журнал полива'));
      await tester.tap(find.text('Журнал полива'));
      await settleDatabase(tester);
      expect(find.text('Кэшированный полив'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await settleDatabase(tester);
    },
  );
}
