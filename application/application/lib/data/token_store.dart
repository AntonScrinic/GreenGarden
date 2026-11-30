import 'package:shared_preferences/shared_preferences.dart';

class TokenStore {
  static const key = 'auth_token';
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);
  Future<void> save(String token) async {
    await (await SharedPreferences.getInstance()).setString(key, token);
  }

  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(key);
  }
}
