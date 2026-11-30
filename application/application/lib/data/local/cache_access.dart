import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../result.dart';
import '../token_store.dart';
import 'local_db.dart';

class CacheStatus extends ChangeNotifier {
  bool offline = false;
  void setOffline(bool value) {
    if (offline == value) return;
    offline = value;
    notifyListeners();
  }
}

class CacheAccess {
  CacheAccess(this.db, this.tokens, this.server, this.status, {this.isActive});
  final LocalDb db;
  final TokenStore tokens;
  final String server;
  final CacheStatus status;
  final bool Function()? isActive;

  Future<String?> scope() async {
    final token = await tokens.read();
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
      final user = claims['sub'];
      if (user is! String || user.isEmpty) return null;
      // JWT parsing is only a cache namespace; authorization is checked by the server.
      return jsonEncode([server, user]);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<Result<T>> read<T>(
    Future<Result<T>> Function() remote,
    Future<T?> Function(String scope) local,
    Future<void> Function(String scope, T value) save,
  ) async {
    final owner = await scope();
    final result = await remote();
    if (isActive != null && !isActive!()) return const Err('Сервер изменён');
    switch (result) {
      case Ok(:final value):
        status.setOffline(false);
        if (owner != null) {
          try {
            await save(owner, value);
          } on DatabaseException {
            /* Online data remains usable. */
          }
        }
        return result;
      case Err(:final kind):
        if (kind != FailureKind.network || owner == null) return result;
        try {
          final cached = await local(owner);
          if (cached == null) return result;
          status.setOffline(true);
          return Ok(cached);
        } on DatabaseException {
          return const Err(
            'Не удалось прочитать сохранённые данные',
            kind: FailureKind.storage,
          );
        }
    }
  }

  Future<Result<T>> write<T>(
    Future<Result<T>> Function() remote,
    Future<void> Function(String, T) save,
  ) async {
    final owner = await scope();
    final result = await remote();
    if (isActive != null && !isActive!()) return const Err('Сервер изменён');
    if (result case Ok(:final value)) {
      status.setOffline(false);
      if (owner != null) {
        try {
          await save(owner, value);
        } on DatabaseException {
          /* The server already saved the change. */
        }
      }
    }
    return result;
  }
}
