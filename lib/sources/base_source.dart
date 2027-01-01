import 'dart:convert';

import 'package:http/http.dart' as http;

import '../services/source_storage.dart';
import 'source.dart';

/// Shared plumbing for built-in sources: configurable domain + local token.
abstract class BaseSource implements MangaSource {
  final _storage = SourceStorage.instance;

  @override
  Future<String> baseUrl() => _storage.baseUrl(id, defaultBaseUrl);

  @override
  Future<void> setBaseUrl(String url) => _storage.setBaseUrl(id, url);

  @override
  Future<bool> get isLoggedIn async =>
      ((await _storage.token(id)) ?? '').isNotEmpty;

  @override
  Future<String?> get username => _storage.username(id);

  Future<String?> get token => _storage.token(id);

  Future<void> saveSession(String token, String username) async {
    await _storage.setToken(id, token);
    await _storage.setUsername(id, username);
  }

  @override
  Future<void> logout() async {
    // Only the token goes; local favorites are kept untouched.
    await _storage.setToken(id, null);
    await _storage.setUsername(id, null);
  }

  Future<Uri> uri(String path, [Map<String, String>? query]) async {
    final base = (await baseUrl()).replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Map<String, String> headers({String? token}) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': token,
      };

  Future<dynamic> getJson(String path,
      {Map<String, String>? query, bool auth = false}) async {
    final resp = await http
        .get(await uri(path, query),
            headers: headers(token: auth ? await token : null))
        .timeout(const Duration(seconds: 20));
    return decode(resp);
  }

  Future<dynamic> postJson(String path, Map<String, dynamic> body,
      {bool auth = false}) async {
    final resp = await http
        .post(await uri(path),
            headers: headers(token: auth ? await token : null),
            body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    return decode(resp);
  }

  dynamic decode(http.Response resp) {
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw SourceException('$name 请求失败（HTTP ${resp.statusCode}），'
          '域名可能已变更，可在源管理里改 API 域名');
    }
    try {
      return jsonDecode(utf8.decode(resp.bodyBytes));
    } catch (_) {
      throw SourceException('$name 返回的不是 JSON，域名可能不对');
    }
  }

  /// Walk nested maps/lists looking for the first list of comic objects.
  List<Map<String, dynamic>> extractList(dynamic data) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    if (data is Map<String, dynamic>) {
      for (final key in ['data', 'list', 'comics', 'docs', 'results', 'items']) {
        final v = data[key];
        if (v != null) {
          final found = extractList(v);
          if (found.isNotEmpty) return found;
        }
      }
    }
    return [];
  }

  String pick(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return '';
  }
}
