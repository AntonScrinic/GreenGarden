import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    this.refreshToken,
    required this.user,
  });
  final String accessToken;
  final String? refreshToken;
  final Map<String, dynamic> user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final token = (json['accessToken'] ?? json['token']) as String;
    if (token.isEmpty) throw const FormatException('Empty access token');
    final user = Map<String, dynamic>.from(json['user'] as Map);
    user['id'] = user['id']?.toString();
    for (final field in ['id', 'name', 'email']) {
      if (user[field] is! String) throw FormatException('Invalid user $field');
    }
    return AuthSession(
      accessToken: token,
      refreshToken: json['refreshToken'] as String?,
      user: user,
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'user': user,
  };
}

class TokenStorage {
  TokenStorage(this.storage);
  final FlutterSecureStorage storage;
  static const key = 'green_garden_session';
  int revision = 0;
  int epoch = 0;
  Future<void> _pending = Future.value();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return operation;
  }

  Future<AuthSession?> read() => _serialize(() async {
    final value = await storage.read(key: key);
    return value == null
        ? null
        : AuthSession.fromJson(jsonDecode(value) as Map<String, dynamic>);
  });

  Future<void> write(AuthSession session) => _serialize(() async {
    await storage.write(key: key, value: jsonEncode(session.toJson()));
    revision++;
  });

  Future<void> clear() {
    revision++;
    epoch++;
    return _serialize(() => storage.delete(key: key));
  }
}
