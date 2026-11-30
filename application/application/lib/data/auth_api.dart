import 'package:flutter/services.dart';

import 'http_api.dart';
import 'result.dart';

class AuthApi {
  AuthApi(this.api);
  final HttpApi api;
  Future<Result<void>> login(String email, String password) =>
      _submit('/auth/login', {'email': email, 'password': password});
  Future<Result<void>> register(String name, String email, String password) =>
      _submit('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      });
  Future<Result<void>> _submit(String path, Map<String, dynamic> body) async {
    final result = await api.request<String>(
      'POST',
      path,
      body: body,
      expected: path.endsWith('register') ? 201 : 200,
      authenticated: false,
      decode: (body) => body['token'] as String,
    );
    switch (result) {
      case Err(:final msg):
        return Err(msg);
      case Ok(:final value):
        try {
          if (!api.active) return const Err('Сервер изменён');
          await api.tokens.save(value);
          if (!api.active) {
            await api.tokens.clear();
            return const Err('Сервер изменён');
          }
          return const Ok(null);
        } on PlatformException {
          return const Err('Не удалось сохранить вход');
        }
    }
  }

  Future<Result<Map<String, dynamic>>> me() =>
      api.request('GET', '/me', decode: (body) => body as Map<String, dynamic>);
  Future<void> logout() => api.tokens.clear();
}
