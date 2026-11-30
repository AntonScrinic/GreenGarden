import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A small HTTP fixture. Production only uses the Python server.
class TestServer {
  bool unauthorized = false;
  bool offline = false;
  int nextId = 24;
  final requests = <http.Request>[];
  final plants = <Map<String, dynamic>>[
    for (var id = 1; id <= 23; id++)
      {
        'id': id,
        'userId': 1,
        'name': 'Растение $id',
        'species': 'Вид',
        'wateringIntervalDays': 7,
        'photoUrl': null,
      },
  ];
  final logs = <Map<String, dynamic>>[];
  final reminders = <Map<String, dynamic>>[];
  late final client = MockClient(handle);
  http.Response json(Object? body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (offline) throw http.ClientException('offline');
    final path = request.url.path;
    if (path == '/auth/login' || path == '/auth/register') {
      return json({
        'token': 'jwt',
        'user': {'id': 1, 'name': 'Анна', 'email': 'anna@test.md'},
      }, path.endsWith('register') ? 201 : 200);
    }
    if (unauthorized) {
      return json({
        'error': {'code': 'UNAUTHORIZED', 'message': 'raw'},
      }, 401);
    }
    if (path == '/me') {
      return json({'id': 1, 'name': 'Анна', 'email': 'anna@test.md'});
    }
    final collection = path.startsWith('/plants')
        ? plants
        : path.startsWith('/watering-logs')
        ? logs
        : reminders;
    if (request.method == 'GET' && path.split('/').length == 3) {
      final found = collection.where(
        (p) => '${p['id']}' == path.split('/').last,
      );
      return found.isEmpty
          ? json({
              'error': {'code': 'NOT_FOUND'},
            }, 404)
          : json(found.first);
    }
    if (request.method == 'GET') {
      final query = request.url.queryParameters;
      final search = query['search'] ?? '';
      final items = collection
          .where(
            (p) =>
                (p['name'] ?? '').toString().contains(search) &&
                (query['plantId'] == null ||
                    '${p['plantId']}' == query['plantId']),
          )
          .toList();
      final page = int.parse(query['page'] ?? '1');
      final limit = int.parse(query['limit'] ?? '20');
      return json({
        'items': items.skip((page - 1) * limit).take(limit).toList(),
        'total': items.length,
        'page': page,
        'limit': limit,
      });
    }
    if (request.method == 'DELETE') {
      collection.removeWhere((p) => '${p['id']}' == path.split('/').last);
      return http.Response('', 204);
    }
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    final item = {
      ...body,
      'id': request.method == 'POST'
          ? nextId++
          : int.parse(path.split('/').last),
      if (path.startsWith('/plants')) 'userId': 1,
    };
    if (request.method == 'POST') {
      collection.insert(0, item);
    } else {
      collection[collection.indexWhere((p) => p['id'] == item['id'])] = item;
    }
    return json(item, request.method == 'POST' ? 201 : 200);
  }
}
