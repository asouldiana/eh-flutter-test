import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// EH tag Chinese translation, data from EhTagTranslation (EhSyringe's
/// database): https://github.com/EhTagTranslation/Database
/// db.text.json is downloaded once and cached locally (only the
/// namespace/tag -> Chinese-name maps are kept, not intros/links);
/// refreshed when older than 7 days. Offline / first-run failure simply
/// falls back to showing the original English tags.
class TagTranslationService {
  TagTranslationService._();
  static final TagTranslationService instance = TagTranslationService._();

  static const _dbUrl =
      'https://github.com/EhTagTranslation/Database/releases/latest/download/db.text.json';
  static const _cacheKey = 'ehTagTranslationCacheV1';
  static const _cacheTimeKey = 'ehTagTranslationCacheTimeV1';

  /// 'female:big breasts' -> '巨乳'
  final Map<String, String> _byNamespaceTag = {};

  /// 'big breasts' -> '巨乳' (first namespace wins)
  final Map<String, String> _byTag = {};

  /// '巨乳' -> 'female:big breasts'
  final Map<String, String> _byChinese = {};

  /// 'female' -> '女性'
  final Map<String, String> _namespaces = {};

  bool _loaded = false;
  Future<void>? _loading;

  bool get isLoaded => _loaded;
  int get size => _byNamespaceTag.length;

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) _decodeCache(cached);
    final cachedAt = prefs.getInt(_cacheTimeKey) ?? 0;
    final stale =
        DateTime.now().millisecondsSinceEpoch - cachedAt > 7 * 24 * 3600 * 1000;
    if (_loaded && !stale) return;
    try {
      final resp = await http
          .get(Uri.parse(_dbUrl))
          .timeout(const Duration(seconds: 60));
      if (resp.statusCode != 200) return;
      _parseDatabase(jsonDecode(utf8.decode(resp.bodyBytes)));
      await prefs.setString(_cacheKey, _encodeCache());
      await prefs.setInt(
          _cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // Keep whatever cache we have; English fallback otherwise.
    }
  }

  void _parseDatabase(dynamic root) {
    if (root is! Map<String, dynamic>) return;
    final data = root['data'];
    if (data is! List) return;
    _byNamespaceTag.clear();
    _byTag.clear();
    _byChinese.clear();
    _namespaces.clear();
    for (final section in data) {
      if (section is! Map<String, dynamic>) continue;
      final ns = section['namespace']?.toString() ?? '';
      final tags = section['data'];
      if (ns.isEmpty || tags is! Map<String, dynamic>) continue;
      tags.forEach((tag, value) {
        final name = value is Map ? value['name']?.toString() ?? '' : '';
        if (name.isEmpty) return;
        if (ns == 'rows') {
          _namespaces[tag] = name;
          return;
        }
        _byNamespaceTag['$ns:$tag'] = name;
        _byTag.putIfAbsent(tag, () => name);
        // Prefer female/mixed over male for ambiguous Chinese names.
        final existing = _byChinese[name];
        if (existing == null ||
            (existing.startsWith('male:') && ns != 'male')) {
          _byChinese[name] = '$ns:$tag';
        }
      });
    }
    _loaded = _byNamespaceTag.isNotEmpty;
  }

  String _encodeCache() => jsonEncode({
        'ns': _namespaces,
        'tags': _byNamespaceTag,
      });

  void _decodeCache(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      (map['ns'] as Map<String, dynamic>? ?? {})
          .forEach((k, v) => _namespaces[k] = v.toString());
      (map['tags'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        final name = v.toString();
        _byNamespaceTag[k] = name;
        final tag = k.substring(k.indexOf(':') + 1);
        _byTag.putIfAbsent(tag, () => name);
        final existing = _byChinese[name];
        if (existing == null ||
            (existing.startsWith('male:') && !k.startsWith('male:'))) {
          _byChinese[name] = k;
        }
      });
      _loaded = _byNamespaceTag.isNotEmpty;
    } catch (_) {}
  }

  /// Chinese name for a tag group header ('female' -> '女性').
  String namespaceName(String namespace) =>
      _namespaces[namespace] ?? namespace;

  /// Chinese name for one tag; falls back to the English original.
  String translate(String namespace, String tag) =>
      _byNamespaceTag['$namespace:$tag'] ?? _byTag[tag] ?? tag;

  /// Map a user query containing Chinese tag names back to EH search
  /// syntax, e.g. '巨乳' -> 'female:"big breasts$"'. Tokens that are
  /// not known Chinese tag names pass through unchanged, so plain
  /// keyword / English tag searches keep working.
  String translateQuery(String query) {
    if (!_loaded || query.trim().isEmpty) return query;
    return query.trim().split(RegExp(r'\s+')).map((token) {
      final hit = _byChinese[token];
      if (hit == null) return token;
      final i = hit.indexOf(':');
      final ns = hit.substring(0, i);
      final tag = hit.substring(i + 1);
      return '$ns:"$tag\$"';
    }).join(' ');
  }
}
