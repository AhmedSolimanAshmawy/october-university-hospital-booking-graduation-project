import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence:
///  • access + refresh tokens → flutter_secure_storage (encrypted)
///  • language    → shared_preferences
class SessionStorage {
  SessionStorage._(this._prefs);
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  static Future<SessionStorage> create() async =>
      SessionStorage._(await SharedPreferences.getInstance());

  static const _kToken = 'auth_token';
  static const _kRefresh = 'refresh_token';
  static const _kLang = 'language_code';

  Future<void> saveToken(String token) => _secure.write(key: _kToken, value: token);
  Future<String?> readToken() => _secure.read(key: _kToken);
  Future<void> saveRefreshToken(String token) =>
      _secure.write(key: _kRefresh, value: token);
  Future<String?> readRefreshToken() => _secure.read(key: _kRefresh);

  /// Removes BOTH the access and the refresh token.
  Future<void> clearToken() async {
    await _secure.delete(key: _kToken);
    await _secure.delete(key: _kRefresh);
  }

  String? get languageCode => _prefs.getString(_kLang);
  Future<void> setLanguageCode(String code) => _prefs.setString(_kLang, code);
}
