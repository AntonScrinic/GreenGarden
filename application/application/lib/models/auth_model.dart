import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/auth_api.dart';
import '../data/result.dart';

class AuthModel extends ChangeNotifier {
  AuthModel(this.api, {required this.loggedIn});
  final AuthApi api;
  bool loggedIn;
  int _session = 0;
  bool busy = false;
  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool loadingProfile = false;
  String? profileError;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? get user =>
      _user == null ? null : Map.unmodifiable(_user!);

  Future<String?> submit(String email, String password, {String? name}) async {
    if (busy) return 'Подождите завершения запроса';
    final session = _session;
    busy = true;
    notifyListeners();
    final result = name == null
        ? await api.login(email, password)
        : await api.register(name, email, password);
    if (_disposed || session != _session) return 'Сессия завершена';
    busy = false;
    switch (result) {
      case Ok():
        _session++;
        loggedIn = true;
      case Err(:final msg):
        notifyListeners();
        return msg;
    }
    notifyListeners();
    return null;
  }

  Future<void> loadProfile() async {
    final session = _session;
    loadingProfile = true;
    profileError = null;
    notifyListeners();
    final result = await api.me();
    if (_disposed || !loggedIn || session != _session) return;
    switch (result) {
      case Ok(:final value):
        _user = value;
      case Err(:final msg):
        profileError = msg;
    }
    loadingProfile = false;
    notifyListeners();
  }

  Future<String?> logout() async {
    try {
      await api.logout();
      expire();
      return null;
    } on PlatformException {
      return 'Не удалось завершить вход';
    }
  }

  void expire() {
    _session++;
    loggedIn = false;
    _user = null;
    profileError = null;
    loadingProfile = false;
    notifyListeners();
  }
}
