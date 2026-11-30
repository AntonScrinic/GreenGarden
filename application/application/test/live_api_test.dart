import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:green_garden/data/auth_api.dart';
import 'package:green_garden/data/http_api.dart';
import 'package:green_garden/data/http_plant_repository.dart';
import 'package:green_garden/data/http_reminder_repository.dart';
import 'package:green_garden/data/http_watering_repository.dart';
import 'package:green_garden/data/plant.dart';
import 'package:green_garden/data/reminder.dart';
import 'package:green_garden/data/result.dart';
import 'package:green_garden/data/token_store.dart';
import 'package:green_garden/data/watering_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'HTTP: register, upload, CRUD, pagination, search, logout and 401',
    () async {
      HttpOverrides.global = null;
      SharedPreferences.setMockInitialValues({});
      final tokens = TokenStore();
      var expired = 0;
      final api = HttpApi(
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://127.0.0.1:18080',
        ),
        tokens,
        onUnauthorized: () => expired++,
      );
      addTearDown(api.client.close);
      final auth = AuthApi(api);
      final email = 'simple-${DateTime.now().microsecondsSinceEpoch}@test.md';
      expect(await auth.register('Анна', email, 'secret123'), isA<Ok<void>>());
      final oldToken = await tokens.read();
      expect(oldToken, isNotNull);
      final photo = (await api.upload(
        XFile.fromData(
          Uint8List.fromList([137, 80, 78, 71]),
          name: 'plant.png',
        ),
      )) as Ok<String>;
      final response = await api.client.get(
        Uri.parse(api.photoUrl(photo.value)),
      );
      expect(response.statusCode, 200);
      expect(response.bodyBytes, [137, 80, 78, 71]);
      final plants = HttpPlantRepository(api);
      final watering = HttpWateringRepository(api);
      final reminders = HttpReminderRepository(api);
      final plant = ((await plants.create(
        Plant(name: 'Монстера', wateringIntervalDays: 7, photoUrl: photo.value),
      )) as Ok<Plant>).value;
      expect(plant.id, greaterThan(0));
      expect(
        ((await plants.fetchAll(search: 'Монстера')) as Ok).value.length,
        1,
      );
      expect(
        ((await plants.fetchAll(search: 'нет совпадения')) as Ok).value,
        isEmpty,
      );
      expect(
        await plants.update(
          Plant(id: plant.id, name: 'Алоэ', wateringIntervalDays: 3),
        ),
        isA<Ok<Plant>>(),
      );
      expect(
        await watering.create(
          WateringLog(plantId: plant.id, date: DateTime.now(), note: 'Полито'),
        ),
        isA<Ok<WateringLog>>(),
      );
      expect(
        ((await watering.fetchAll(plantId: plant.id)) as Ok).value.length,
        1,
      );
      final reminder = ((await reminders.create(
        Reminder(plantId: plant.id, type: 'watering', dueDate: DateTime.now()),
      )) as Ok<Reminder>).value;
      expect(
        ((await reminders.update(
          reminder.toggle(),
        )) as Ok<Reminder>).value.isDone,
        true,
      );
      expect(await reminders.delete(reminder.id), isA<Ok<void>>());
      for (var i = 0; i < 21; i++) {
        expect(
          await plants.create(
            Plant(name: 'Растение $i', wateringIntervalDays: 1),
          ),
          isA<Ok<Plant>>(),
        );
      }
      expect(((await plants.fetchAll()) as Ok).value.length, 20);
      expect(((await plants.fetchAll(page: 2)) as Ok).value.length, 2);
      expect(((await plants.count()) as Ok).value, 22);
      expect(await plants.delete(plant.id), isA<Ok<void>>());
      expect(((await watering.fetchAll()) as Ok).value, isEmpty);
      await auth.logout();
      expect(await tokens.read(), isNull);
      expect(await auth.login(email, 'secret123'), isA<Ok<void>>());
      expect((await auth.me()), isA<Ok<Map<String, dynamic>>>());
      // A JWT signed with a different secret fails verification just like a forged token.
      await tokens.save('invalid-jwt');
      expect(await plants.fetchAll(), isA<Err<List<Plant>>>());
      expect(expired, 1);
      expect(await tokens.read(), isNull);
      final headers = {'Authorization': 'Bearer $oldToken'};
      expect(
        (await http.get(api.uri('/me'), headers: headers)).statusCode,
        200,
      );
    },
    skip: !const bool.fromEnvironment('LIVE_API'),
  );
}
