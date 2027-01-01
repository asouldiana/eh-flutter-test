import '../models/gallery.dart';
import '../models/gallery_detail.dart';

/// One extension source = one manga site (Mihon-style).
/// Implementations must never throw away local data: account data is
/// merged into local favorites by [FavoritesService.mergeAccountFavorites].
enum BrowseMode { hot, ranking, latest, recommend }

abstract class MangaSource {
  String get id;            // stable, e.g. 'jmcomic' / 'picacg'
  String get name;          // display name
  String get description;
  String get defaultBaseUrl;
  bool get supportsLogin => true;

  /// Current API base URL (user-configurable, domains change often).
  Future<String> baseUrl();
  Future<void> setBaseUrl(String url);

  Future<List<Gallery>> search(String query, {int page = 1});

  /// Home feed for a mode; sources override with their hot/ranking
  /// endpoints, default is a plain empty search.
  Future<List<Gallery>> browse(BrowseMode mode, {int page = 1}) =>
      search('', page: page);
  Future<GalleryDetail> detail(Gallery gallery);

  /// Direct image URLs for the reader, in page order.
  Future<List<String>> pageImages(Gallery gallery);

  /// Log in with the site account; returns and persists the token locally.
  Future<String> login(String username, String password);
  Future<void> logout();
  Future<bool> get isLoggedIn;
  Future<String?> get username;

  /// Favorites stored on the account (server side). Empty when logged out.
  Future<List<Gallery>> accountFavorites();
}

class SourceException implements Exception {
  SourceException(this.message);
  final String message;
  @override
  String toString() => message;
}
