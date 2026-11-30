import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import 'result.dart';
import 'token_store.dart';

class HttpApi {
  HttpApi(
    this.baseUrl,
    this.tokens, {
    http.Client? client,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 8),
  }) : client = client ?? http.Client();
  final String baseUrl;
  bool active = true;
  final TokenStore tokens;
  final http.Client client;
  final Duration timeout;
  void Function()? onUnauthorized;

  Uri uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);
  String photoUrl(String path) => Uri.parse(baseUrl).resolve(path).toString();

  Future<Map<String, String>> headers(bool authenticated) async => {
    'Content-Type': 'application/json',
    if (authenticated) 'Authorization': 'Bearer ${await tokens.read() ?? ''}',
  };

  String message(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final error = body['error'] as Map<String, dynamic>;
    return switch (error['code']) {
      'UNAUTHORIZED' => 'Неверный email или пароль',
      'EMAIL_TAKEN' => 'Аккаунт с этим email уже существует',
      'VALIDATION_ERROR' => 'Проверьте заполненные поля',
      'NOT_FOUND' => 'Запись не существует',
      _ => 'Ошибка сервера (${response.statusCode})',
    };
  }

  Future<Result<T>> request<T>(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    int expected = 200,
    bool authenticated = true,
    required T Function(dynamic) decode,
  }) => _guard(() async {
    final request = http.Request(method, uri(path, query));
    request.headers.addAll(await headers(authenticated));
    if (body != null) request.body = jsonEncode(body);
    // Timeout covers sending AND reading the complete response body.
    if (!active) return const Err('Сервер изменён');
    final response = await (() async => http.Response.fromStream(
      await client.send(request),
    ))().timeout(timeout);
    if (!active) return const Err('Сервер изменён');
    if (response.statusCode == 401 && authenticated) {
      await tokens.clear();
      onUnauthorized?.call();
      return const Err(
        'Сессия истекла — войдите снова',
        kind: FailureKind.unauthorized,
      );
    }
    if (response.statusCode != expected) {
      return Err(
        message(response),
        kind: response.statusCode == 404
            ? FailureKind.notFound
            : FailureKind.other,
      );
    }
    if (expected == 204) {
      return Ok(decode(null)); // no jsonDecode for an empty body
    }
    return Ok(decode(jsonDecode(response.body)));
  });

  Future<Result<String>> upload(XFile file) => _guard(() async {
    if (await file.length() > 5 * 1024 * 1024 - 4096) {
      return const Err(
        'Фото слишком большое: максимум 5 МБ вместе с данными запроса',
      );
    }
    final request = http.MultipartRequest('POST', uri('/files'));
    request.headers['Authorization'] = 'Bearer ${await tokens.read() ?? ''}';
    final extension = file.name.split('.').last.toLowerCase();
    final type = switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        await file.readAsBytes(),
        filename: file.name,
        contentType: MediaType.parse(type),
      ),
    );
    final response = await (() async => http.Response.fromStream(
      await client.send(request),
    ))().timeout(const Duration(seconds: 20));
    if (!active) return const Err('Сервер изменён');
    if (response.statusCode == 401) {
      await tokens.clear();
      onUnauthorized?.call();
      return const Err(
        'Сессия истекла — войдите снова',
        kind: FailureKind.unauthorized,
      );
    }
    if (response.statusCode != 201) return Err(message(response));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return Ok(data['url'] as String);
  });

  Future<Result<T>> _guard<T>(Future<Result<T>> Function() action) async {
    try {
      return await action();
    } on http.ClientException {
      return const Err(
        'Нет сети — повторите попытку',
        kind: FailureKind.network,
      );
    } on TimeoutException {
      return const Err('Сервер не отвечает', kind: FailureKind.network);
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on PlatformException {
      return const Err('Не удалось прочитать или сохранить настройки');
    }
  }

  // Related lists are read completely: watering status must include older pages.
  Future<Result<List<T>>> collection<T>(
    String path,
    T Function(Map<String, dynamic>) decode, {
    int? plantId,
  }) async {
    final items = <T>[];
    for (var page = 1; ; page++) {
      final result = await request<List<T>>(
        'GET',
        path,
        query: {
          'page': '$page',
          'limit': '100',
          if (plantId != null) 'plantId': '$plantId',
        },
        decode: (body) => (body['items'] as List)
            .map((j) => decode(j as Map<String, dynamic>))
            .toList(),
      );
      switch (result) {
        case Err(:final msg, :final kind):
          return Err(msg, kind: kind);
        case Ok(:final value):
          items.addAll(value);
          if (value.length < 100) return Ok(items);
      }
    }
  }
}
