import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import '../services/eh_api.dart';
import '../services/storage_service.dart';
import 'source.dart';

/// Built-in E-Hentai source, adapted to the same interface as the
/// extension sources. Existing home/search/detail flow is unchanged;
/// this only lets EH appear alongside 禁漫天堂 / picACG in 源管理.
class EhSource implements MangaSource {
  @override
  String get id => 'eh';
  @override
  String get name => 'E-Hentai';
  @override
  String get description => '内置源，首页/搜索即此源；ExHentai 在设置里填 Cookie';
  @override
  String get defaultBaseUrl => 'https://e-hentai.org';
  @override
  bool get supportsLogin => false;

  @override
  Future<String> baseUrl() async => StorageService.instance.baseUrl;
  @override
  Future<void> setBaseUrl(String url) async =>
      throw SourceException('E-Hentai 域名在设置里切换表站/里站');

  @override
  Future<List<Gallery>> search(String query, {int page = 1}) =>
      EhApi.instance.fetchGalleries(query: query, page: page - 1);

  @override
  Future<GalleryDetail> detail(Gallery gallery) =>
      EhApi.instance.fetchDetail(gallery);

  @override
  Future<List<String>> pageImages(Gallery gallery) async =>
      (await detail(gallery)).pageUrls;

  @override
  Future<String> login(String username, String password) async =>
      throw SourceException('E-Hentai 请在设置里填登录 Cookie');
  @override
  Future<void> logout() async {}
  @override
  Future<bool> get isLoggedIn async =>
      StorageService.instance.cookie.isNotEmpty;
  @override
  Future<String?> get username async => null;
  @override
  Future<List<Gallery>> accountFavorites() async => [];
}
