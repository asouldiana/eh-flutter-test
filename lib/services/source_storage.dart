import 'package:shared_preferences/shared_preferences.dart';

/// Per-source local storage: API domain, login token, username, enabled.
/// Tokens stay on this device only (SharedPreferences), never uploaded.
class SourceStorage {
  SourceStorage._();
  static final SourceStorage instance = SourceStorage._();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> baseUrl(String sourceId, String fallback) async =>
      (await _prefs).getString('source.$sourceId.baseUrl') ?? fallback;

  Future<void> setBaseUrl(String sourceId, String url) async =>
      (await _prefs).setString('source.$sourceId.baseUrl', url.trim());

  Future<String?> token(String sourceId) async =>
      (await _prefs).getString('source.$sourceId.token');

  Future<void> setToken(String sourceId, String? token) async {
    final prefs = await _prefs;
    if (token == null || token.isEmpty) {
      await prefs.remove('source.$sourceId.token');
    } else {
      await prefs.setString('source.$sourceId.token', token);
    }
  }

  Future<String?> username(String sourceId) async =>
      (await _prefs).getString('source.$sourceId.username');

  Future<void> setUsername(String sourceId, String? name) async {
    final prefs = await _prefs;
    if (name == null || name.isEmpty) {
      await prefs.remove('source.$sourceId.username');
    } else {
      await prefs.setString('source.$sourceId.username', name);
    }
  }

  Future<bool> enabled(String sourceId) async =>
      (await _prefs).getBool('source.$sourceId.enabled') ?? true;

  Future<void> setEnabled(String sourceId, bool value) async =>
      (await _prefs).setBool('source.$sourceId.enabled', value);
}
