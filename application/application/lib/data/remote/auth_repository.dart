import 'package:dio/dio.dart';

import '../../core/app_exception.dart';
import 'api_client.dart';
import 'token_storage.dart';

class AuthRepository {
  AuthRepository(this.api);
  final ApiClient api;

  Future<AuthSession?> restore() async {
    try {
      return await api.tokens.read();
    } on FormatException {
      await api.tokens.clear();
      return null;
    } on TypeError {
      await api.tokens.clear();
      return null;
    }
  }

  Future<AuthSession> login(String email, String password) =>
      _authenticate('/auth/login', {'email': email, 'password': password});

  Future<AuthSession> register(String name, String email, String password) =>
      _authenticate('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      });

  Future<AuthSession> _authenticate(String path, Map<String, dynamic> body) =>
      api.run(() async {
        final response = await api.authDio.post<Map<String, dynamic>>(
          path,
          data: body,
        );
        if (response.data == null) {
          throw const AppException('The server returned an empty session.');
        }
        final session = AuthSession.fromJson(response.data!);
        api.tokens.epoch++;
        await api.tokens.write(session);
        return session;
      });

  Future<void> logout() async {
    final session = await api.tokens.read();
    await api.tokens.clear();
    if (session?.refreshToken != null) {
      // Local logout works even when the laboratory server is stopped.
      try {
        await api.authDio.post<dynamic>(
          '/auth/logout',
          data: {'refreshToken': session!.refreshToken},
        );
      } on DioException {
        /* Local credentials have already been removed. */
      }
    }
  }
}
