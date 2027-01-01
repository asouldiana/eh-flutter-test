import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import 'base_source.dart';
import 'source.dart';

/// 禁漫天堂 (JMComic) source — skeleton.
///
/// JM's official API domains rotate and responses are obfuscated, so the
/// domain is user-configurable (源管理页) and parsing is tolerant. Endpoints
/// below follow the commonly used mobile API shape; if the site changes,
/// adjust here / change the domain, the rest of the app is unaffected.
class JmComicSource extends BaseSource {
  @override
  String get id => 'jmcomic';
  @override
  String get name => '禁漫天堂';
  @override
  String get description => 'JMComic，账号收藏登录后与本地收藏合并';
  @override
  String get defaultBaseUrl => 'https://www.jmapinodeudzn.net';

  Gallery _toGallery(Map<String, dynamic> m) => Gallery(
        id: pick(m, ['id', 'album_id', 'aid']),
        token: '',
        title: pick(m, ['name', 'title']),
        coverUrl: pick(m, ['image', 'cover', 'thumb']),
        url: pick(m, ['url']),
        category: pick(m, ['category', 'type']),
        uploader: pick(m, ['author']),
        sourceId: id,
      );

  @override
  Future<List<Gallery>> search(String query, {int page = 1}) async {
    final data = await getJson('/search',
        query: {'search_query': query, 'page': '$page'}, auth: true);
    return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
  }

  @override
  Future<List<Gallery>> browse(BrowseMode mode, {int page = 1}) async {
    final path = switch (mode) {
      BrowseMode.hot || BrowseMode.ranking => '/promote',
      BrowseMode.latest => '/latest',
      BrowseMode.recommend => '/search',
    };
    final data = await getJson(path, query: {'page': '$page'}, auth: true);
    return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
  }

  @override
  Future<GalleryDetail> detail(Gallery gallery) async {
    final data = await getJson('/album', query: {'id': gallery.id}, auth: true);
    final m = data is Map<String, dynamic> ? data : <String, dynamic>{};
    return GalleryDetail(
      gallery: gallery,
      thumbUrls: const [],
      pageUrls: await pageImages(gallery),
      tagGroups: {
        if (m['tags'] is List)
          '标签': (m['tags'] as List).map((e) => e.toString()).toList(),
      },
    );
  }

  @override
  Future<List<String>> pageImages(Gallery gallery) async {
    final data = await getJson('/chapter', query: {'id': gallery.id}, auth: true);
    final m = data is Map<String, dynamic> ? data : <String, dynamic>{};
    final images = m['images'] ?? m['pages'];
    if (images is List) return images.map((e) => e.toString()).toList();
    throw SourceException('禁漫天堂未返回页图，接口可能已变更');
  }

  @override
  Future<String> login(String username, String password) async {
    final data = await postJson('/login',
        {'username': username, 'password': password});
    final m = data is Map<String, dynamic> ? data : <String, dynamic>{};
    final token = pick(m, ['token', 's', 'session']);
    if (token.isEmpty) throw SourceException('禁漫天堂登录失败，检查账号密码或域名');
    await saveSession(token, username);
    return token;
  }

  @override
  Future<List<Gallery>> accountFavorites() async {
    if (!await isLoggedIn) return [];
    final data = await getJson('/favorite', query: {'page': '1'}, auth: true);
    return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
  }
}
