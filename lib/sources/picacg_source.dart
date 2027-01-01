import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import 'base_source.dart';
import 'source.dart';

/// picACG (哔咔) source — skeleton.
///
/// picACG's API requires signed headers (api-key + HMAC signature) whose
/// values ship inside the official app and rotate; they are intentionally
/// NOT hard-coded here. Fill them via [extraHeaders] once obtained from a
/// legitimate client build, or point the domain at a compatible gateway.
/// Domain is user-configurable in 源管理页.
class PicacgSource extends BaseSource {
  @override
  String get id => 'picacg';
  @override
  String get name => 'picACG';
  @override
  String get description => '哔咔漫画，账号收藏登录后与本地收藏合并';
  @override
  String get defaultBaseUrl => 'https://picaapi.picacomic.com';

  /// TODO: api-key / signature headers for the official API.
  Map<String, String> get extraHeaders => const {
        'app-channel': '1',
        'app-version': '2.2.1.3.3.4',
        'app-platform': 'android',
        'app-uuid': 'defaultUuid',
        'image-quality': 'original',
      };

  @override
  Map<String, String> headers({String? token}) => {
        ...super.headers(token: token),
        ...extraHeaders,
      };

  Gallery _toGallery(Map<String, dynamic> m) {
    final thumb = m['thumb'];
    var cover = '';
    if (thumb is Map<String, dynamic>) {
      final server = pick(thumb, ['fileServer']);
      final path = pick(thumb, ['path']);
      cover = server.isEmpty ? path : '$server/static/$path';
    }
    return Gallery(
      id: pick(m, ['_id', 'id']),
      token: '',
      title: pick(m, ['title', 'name']),
      coverUrl: cover,
      url: '',
      category: pick(m, ['categories']),
      uploader: pick(m, ['author']),
      pages: m['pagesCount'] is int ? m['pagesCount'] as int : 0,
      sourceId: id,
    );
  }

  @override
  Future<List<Gallery>> search(String query, {int page = 1}) async {
    final data = await postJson('/comics/advanced-search?page=$page',
        {'keyword': query, 'sort': 'dd'}, auth: true);
    return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
  }

  @override
  Future<List<Gallery>> browse(BrowseMode mode, {int page = 1}) async {
    if (mode == BrowseMode.hot || mode == BrowseMode.ranking) {
      final data = await getJson('/comics/leaderboard',
          query: {'tt': 'H24', 'ct': 'VC'}, auth: true);
      return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
    }
    return search('', page: page);
  }

  @override
  Future<GalleryDetail> detail(Gallery gallery) async {
    final data = await getJson('/comics/${gallery.id}', auth: true);
    final list = extractList(data);
    final m = list.isNotEmpty
        ? list.first
        : (data is Map<String, dynamic> ? data : <String, dynamic>{});
    return GalleryDetail(
      gallery: gallery,
      thumbUrls: const [],
      pageUrls: const [],
      tagGroups: {
        if (m['tags'] is List)
          '标签': (m['tags'] as List).map((e) => e.toString()).toList(),
      },
    );
  }

  @override
  Future<List<String>> pageImages(Gallery gallery) async {
    // Episodes first, then pages of the first episode.
    final eps = await getJson('/comics/${gallery.id}/eps?page=1', auth: true);
    final epList = extractList(eps);
    final order = epList.isEmpty ? 1 : (epList.first['order'] as int? ?? 1);
    final data = await getJson(
        '/comics/${gallery.id}/order/$order/pages?page=1', auth: true);
    return extractList(data).map((m) {
      final media = m['media'];
      if (media is Map<String, dynamic>) {
        return '${pick(media, ['fileServer'])}/static/${pick(media, ['path'])}';
      }
      return pick(m, ['url', 'image']);
    }).where((u) => u.isNotEmpty).toList();
  }

  @override
  Future<String> login(String username, String password) async {
    final data = await postJson(
        '/auth/sign-in', {'email': username, 'password': password});
    final m = data is Map<String, dynamic> ? data : <String, dynamic>{};
    final inner = m['data'];
    final token = inner is Map<String, dynamic>
        ? pick(inner, ['token'])
        : pick(m, ['token']);
    if (token.isEmpty) throw SourceException('picACG 登录失败，检查账号密码或签名头');
    await saveSession(token, username);
    return token;
  }

  @override
  Future<List<Gallery>> accountFavorites() async {
    if (!await isLoggedIn) return [];
    final data = await getJson('/users/favourite?s=dd&page=1', auth: true);
    return extractList(data).map(_toGallery).where((g) => g.id.isNotEmpty).toList();
  }
}
