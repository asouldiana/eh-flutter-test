import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import 'base_source.dart';
import 'source.dart';

/// Built-in web-manga source for the 3rd build: a simplified web client
/// inside the app — home / categories / ranking / search / reading /
/// login / subscriptions, all through the site's public JSON API.
/// The API domain is user-configurable in source management because
/// domains rotate. Parsing is tolerant: unknown shapes degrade to an
/// empty list instead of crashing.
class WebMangaSource extends BaseSource {
  @override
  String get id => 'webmanga';
  @override
  String get name => '网页漫画';
  @override
  String get description => '网页简化端：浏览、分类、排行、搜索、阅读、订阅';
  @override
  String get defaultBaseUrl => 'https://api.copymanga.org';

  Map<String, String> _apiHeaders({String? token}) => {
        'Accept': 'application/json',
        'platform': '3',
        'version': '2023.08.15',
        'region': '1',
        'webp': '1',
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
        if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
      };

  Future<dynamic> _get(String path,
      {Map<String, String>? query, bool auth = false}) async {
    final resp = await http
        .get(await uri(path, query),
            headers: _apiHeaders(token: auth ? await token : null))
        .timeout(const Duration(seconds: 20));
    return decode(resp);
  }

  Gallery _toGallery(Map<String, dynamic> m) {
    final comic = (m['comic'] as Map<String, dynamic>?) ?? m;
    final pathWord = pick(comic, ['path_word', 'pathWord', 'id']);
    return Gallery(
      id: pathWord,
      token: pathWord,
      title: pick(comic, ['name', 'title']),
      coverUrl: pick(comic, ['cover', 'cover_url', 'image']),
      url: pathWord,
      category: pick(comic, ['status', 'region']),
      uploader: pick(comic, ['author']),
      posted: pick(comic, ['datetime_updated', 'updated_at']),
      sourceId: id,
    );
  }

  List<Gallery> _parseList(dynamic data) =>
      extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();

  @override
  Future<List<Gallery>> browse(BrowseMode mode, {int page = 1}) async {
    final offset = '${(page - 1) * 20}';
    final data = switch (mode) {
      BrowseMode.hot => await _get('/api/v3/recs',
          query: {'pos': '3200102', 'limit': '20', 'offset': offset}),
      BrowseMode.ranking => await _get('/api/v3/ranks',
          query: {'type': '1', 'limit': '20', 'offset': offset}),
      BrowseMode.latest => await _get('/api/v3/comics',
          query: {'ordering': '-datetime_updated', 'limit': '20', 'offset': offset}),
      BrowseMode.recommend => await _get('/api/v3/recs',
          query: {'pos': '3200101', 'limit': '20', 'offset': offset}),
    };
    return _parseList(data);
  }

  /// Category listing (theme slug from the site, e.g. 'rexue').
  Future<List<Gallery>> category(String theme, {int page = 1}) async {
    final data = await _get('/api/v3/comics', query: {
      'theme': theme,
      'limit': '20',
      'offset': '${(page - 1) * 20}',
    });
    return _parseList(data);
  }

  @override
  Future<List<Gallery>> search(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return browse(BrowseMode.hot, page: page);
    final data = await _get('/api/v3/search/comic', query: {
      'q': query.trim(),
      'q_type': '',
      'limit': '20',
      'offset': '${(page - 1) * 20}',
    });
    return _parseList(data);
  }

  /// Chapter list: (uuid, name) in reading order.
  Future<List<({String uuid, String name})>> chapters(Gallery gallery) async {
    final data = await _get(
        '/api/v3/comic/${gallery.token}/group/default/chapters',
        query: {'limit': '500', 'offset': '0'});
    return extractList(data)
        .map((m) => (
              uuid: pick(m, ['uuid', 'id']),
              name: pick(m, ['name', 'title']),
            ))
        .where((c) => c.uuid.isNotEmpty)
        .toList();
  }

  @override
  Future<GalleryDetail> detail(Gallery gallery) async {
    final chs = await chapters(gallery);
    return GalleryDetail(
      gallery: gallery,
      thumbUrls: const [],
      pageUrls: [for (final c in chs) c.uuid],
      tagGroups: {
        if (chs.isNotEmpty) '章节': [for (final c in chs) c.name],
      },
    );
  }

  @override
  Future<List<String>> pageImages(Gallery gallery) async {
    final chs = await chapters(gallery);
    if (chs.isEmpty) throw SourceException('没有找到章节');
    return chapterImages(gallery, chs.first.uuid);
  }

  Future<List<String>> chapterImages(Gallery gallery, String uuid) async {
    final data = await _get(
        '/api/v3/comic/${gallery.token}/chapter/$uuid',
        auth: true);
    final urls = <String>[];
    void walk(dynamic v) {
      if (v is String && (v.startsWith('http') && v.contains('.'))) {
        if (RegExp(r'\.(jpg|jpeg|png|webp)').hasMatch(v)) urls.add(v);
      } else if (v is List) {
        for (final e in v) {
          walk(e);
        }
      } else if (v is Map) {
        // Prefer the ordered contents list when present.
        final contents = v['contents'];
        if (contents is List) {
          for (final e in contents) {
            walk(e);
          }
          return;
        }
        for (final e in v.values) {
          walk(e);
        }
      }
    }

    walk(data);
    return urls.toSet().toList();
  }

  @override
  Future<String> login(String username, String password) async {
    final resp = await http
        .post(await uri('/api/v3/login'),
            headers: _apiHeaders(),
            body: {
              'username': username,
              'password': password,
              'salt': '0',
            })
        .timeout(const Duration(seconds: 20));
    final data = decode(resp);
    String tok = '';
    void find(dynamic v) {
      if (tok.isNotEmpty) return;
      if (v is Map) {
        for (final k in ['token', 'access_token']) {
          if (v[k] is String && (v[k] as String).isNotEmpty) {
            tok = v[k] as String;
            return;
          }
        }
        for (final e in v.values) {
          find(e);
        }
      }
    }

    find(data);
    if (tok.isEmpty) throw SourceException('登录失败，请检查账号密码');
    await saveSession(tok, username);
    return tok;
  }

  @override
  Future<List<Gallery>> accountFavorites() async {
    if (!await isLoggedIn) return [];
    try {
      final data = await _get('/api/v3/member/collect/comics',
          query: {'limit': '100', 'offset': '0'}, auth: true);
      return _parseList(data);
    } catch (_) {
      return [];
    }
  }

  // Keep jsonEncode referenced for future POST bodies.
  static String encodeBody(Map<String, dynamic> b) => jsonEncode(b);
}
