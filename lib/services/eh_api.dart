import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import 'storage_service.dart';

class EhApiException implements Exception {
  EhApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// E-Hentai / ExHentai HTML client.
///
/// Request shape and list parsing follow Ehviewer_CN_SXJ
/// (https://github.com/xiaojieonly/Ehviewer_CN_SXJ, Apache-2.0):
/// EhUrl for paths/referer, EhConfig for the `nw=1` content-warning
/// cookie, GalleryListParser for `.itg` row parsing across the
/// compact / extended / thumbnail / minimal layouts, and EhEngine /
/// TopListParser for sadpanda / offensive / ban detection. Failures
/// throw [EhApiException] with a readable reason instead of silently
/// returning an empty list.
class EhApi {
  EhApi._();
  static final EhApi instance = EhApi._();

  final _storage = StorageService.instance;

  static const _offensiveString =
      '<p>(And if you choose to ignore this warning, you lose all rights '
      'to complain about it in the future.)</p>';
  static const _piningString = '<p>This gallery is pining for the fjords.</p>';

  /// Default cookies merged under the user's own cookie string.
  /// `nw=1` (EhConfig.KEY_CONTENT_WARNING = CONTENT_WARNING_NOT_SHOW)
  /// skips the offensive-content warning interstitial; a user-supplied
  /// `nw` value wins over the default.
  String get _cookieHeader {
    final merged = <String, String>{'nw': '1'};
    var raw = _storage.cookie.trim();
    if (raw.toLowerCase().startsWith('cookie:')) {
      raw = raw.substring('cookie:'.length).trim();
    }
    for (final part in raw.split(';')) {
      final pair = part.trim();
      if (pair.isEmpty) continue;
      final eq = pair.indexOf('=');
      if (eq <= 0) continue;
      merged[pair.substring(0, eq).trim()] = pair.substring(eq + 1).trim();
    }
    return merged.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  Map<String, String> get _headers => {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/118.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;'
            'q=0.9,image/avif,image/webp,*/*;q=0.8',
        'Accept-Language': 'zh-CN,zh;q=0.9,en-US;q=0.8,en;q=0.7',
        // EhUrl.getReferer(): site root, no trailing slash.
        'Referer': _storage.baseUrl,
        'Cookie': _cookieHeader,
      };

  Future<dom.Document> _get(String url) async {
    final http.Response response;
    try {
      response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 30));
    } on EhApiException {
      rethrow;
    } catch (e) {
      throw EhApiException('网络请求失败：$e');
    }
    final body = response.body;
    _throwIfBlocked(response, body);
    if (response.statusCode != 200) {
      throw EhApiException(
          '请求失败：HTTP ${response.statusCode}'
          '${response.statusCode == 403 ? '（可能需要登录 Cookie 或切换表站/里站）' : ''}');
    }
    return html_parser.parse(body);
  }

  /// Sadpanda / offensive / ban pages must surface as errors, never as
  /// an empty gallery list.
  void _throwIfBlocked(http.Response response, String body) {
    final disposition = response.headers['content-disposition'] ?? '';
    final contentType = response.headers['content-type'] ?? '';
    final contentLength = response.headers['content-length'] ?? '';
    // EhEngine sad-panda triple: disposition + gif + exact length.
    if (disposition.contains('sadpanda.jpg') ||
        (contentType.contains('image/gif') && contentLength == '9615')) {
      throw EhApiException(
          'Sad Panda：里站需要有效的登录 Cookie'
          '（ipb_member_id / ipb_pass_hash），请在设置里填写，或切回表站');
    }
    if (body.contains('exhentai.org/img/kokomade.jpg')) {
      throw EhApiException('今回はここまで：里站配额/权限不足，请检查登录 Cookie');
    }
    // Both "This IP address has been temporarily banned..." and the
    // older "Your IP address..." wording contain this phrase.
    if (body.contains('temporarily banned') ||
        body.contains('has been banned')) {
      final expiry =
          RegExp(r'The ban expires in [^.]+').firstMatch(body)?.group(0);
      throw EhApiException(
          'IP 被临时封禁（请求过快）${expiry != null ? '，$expiry' : ''}，请稍后再试');
    }
    if (body.contains(_offensiveString)) {
      throw EhApiException('站点返回了内容警告页，请检查 Cookie（需带 nw=1）后重试');
    }
    if (body.contains(_piningString) ||
        body.contains('This gallery is unavailable')) {
      throw EhApiException('该画廊已下架或不可用');
    }
  }

  static final _galleryRe = RegExp(r'/g/(\d+)/([0-9a-f]+)/?');
  static final _pagesRe = RegExp(r'(\d+)\s*pages?');

  /// Front page / search / popular / toplist.
  ///
  /// Paths follow EhUrl: popular is `<host>/popular` with no page or
  /// search parameters, toplist is always `https://e-hentai.org/toplist.php`
  /// (the EX site has no toplist), everything else is the front/search
  /// page with `page` / `f_search` / `f_cats` (exclusion bitmask,
  /// 0 = all categories). Popular and toplist are single fixed lists,
  /// so pages past the first return empty (end of list).
  Future<List<Gallery>> fetchGalleries({
    String query = '',
    int page = 0,
    int categoryBits = 0,
    String path = '/',
  }) async {
    if (path == '/popular' || path == 'popular') {
      if (page > 0) return const [];
      final doc = await _get('${_storage.baseUrl}/popular');
      return _parseGalleryList(doc);
    }
    if (path == '/toplist.php' || path == 'toplist.php') {
      if (page > 0) return const [];
      final doc = await _get('https://e-hentai.org/toplist.php');
      return _parseTopList(doc);
    }
    final params = <String, String>{
      if (page > 0) 'page': '$page',
      if (query.isNotEmpty) 'f_search': query,
      if (categoryBits != 0) 'f_cats': '$categoryBits',
    };
    final uri = Uri.parse('${_storage.baseUrl}/')
        .replace(queryParameters: params.isEmpty ? null : params);
    final doc = await _get(uri.toString());
    return _parseGalleryList(doc);
  }

  /// GalleryListParser: iterate the rows of `.itg` (table rows for
  /// compact/extended/minimal, `.gl1t` children for thumbnail) and
  /// read glname / glthumb / glcat / cn / cs from each row.
  List<Gallery> _parseGalleryList(dom.Document doc) {
    final itg = doc.querySelector('.itg');
    if (itg == null) {
      if ((doc.body?.text ?? '').contains('No hits found')) return const [];
      throw EhApiException('未解析到画廊列表：页面结构异常，或需要登录 Cookie');
    }
    final rows = itg.localName == 'table'
        ? itg.querySelectorAll('tr')
        : itg.children;
    final galleries = <Gallery>[];
    final seen = <String>{};
    for (final row in rows) {
      final gallery = _parseGalleryRow(row);
      if (gallery != null && seen.add(gallery.id)) galleries.add(gallery);
    }
    if (galleries.isEmpty) {
      if ((doc.body?.text ?? '').contains('No hits found')) return const [];
      throw EhApiException('未解析到画廊列表：页面结构异常，或需要登录 Cookie');
    }
    return galleries;
  }

  Gallery? _parseGalleryRow(dom.Element row) {
    final glname = row.querySelector('.glname');
    if (glname == null) return null; // table header row
    dom.Element? anchor = glname.querySelector('a');
    if (anchor == null && glname.parent?.localName == 'a') {
      anchor = glname.parent;
    }
    anchor ??= row.querySelector('a[href*="/g/"]');
    final href = anchor?.attributes['href'] ?? '';
    final match = _galleryRe.firstMatch(href);
    if (match == null) return null;
    final id = match.group(1)!;
    final token = match.group(2)!;

    final cover = _coverUrl(row);
    final title = row.querySelector('.glink')?.text.trim() ??
        (glname.children.isEmpty ? glname.text.trim() : '');
    final resolvedTitle = title.isNotEmpty
        ? title
        : (row.querySelector('img')?.attributes['title']?.trim() ?? '');
    if (resolvedTitle.isEmpty) return null;

    final category = row.querySelector('.glcat .cn, .glcat .cs')?.text.trim() ??
        row.querySelector('.cn, .cs')?.text.trim() ??
        '';
    // Row text concatenates without separators ("10:59" + "26 pages"
    // would read as 5926), so match the standalone pages element.
    var pages = 0;
    for (final el in row.querySelectorAll('div, td')) {
      final m = _pagesRe.firstMatch(el.text.trim());
      if (m != null && el.text.trim() == m.group(0)) {
        pages = int.tryParse(m.group(1)!) ?? 0;
        break;
      }
    }
    final uploader =
        row.querySelector('a[href*="/uploader/"]')?.text.trim() ?? '';
    final posted = row.querySelector('#posted_$id')?.text.trim() ?? '';

    return Gallery(
      id: id,
      token: token,
      title: resolvedTitle,
      coverUrl: cover,
      url: '${_storage.baseUrl}/g/$id/$token/',
      category: category,
      uploader: uploader,
      pages: pages,
      posted: posted,
      tags: row
          .querySelectorAll('.gt, .gtl')
          .map((e) {
            final titleAttr = e.attributes['title']?.trim() ?? '';
            return titleAttr.isNotEmpty ? titleAttr : e.text.trim();
          })
          .where((t) => t.isNotEmpty)
          .toList(),
    );
  }

  /// Cover from glthumb (compact/minimal) or gl1e/gl3t
  /// (extended/thumbnail); lazy-loaded covers carry the real URL in
  /// `data-src` while `src` is a 1px placeholder.
  String _coverUrl(dom.Element row) {
    for (final selector in ['.glthumb img', '.gl1e img', '.gl3t img']) {
      final url = _imgUrl(row.querySelector(selector));
      if (url.isNotEmpty) return url;
    }
    for (final img in row.querySelectorAll('img')) {
      final url = _imgUrl(img);
      if (url.isNotEmpty &&
          !url.contains('/g/td.png') &&
          !url.contains('/g/mr.gif')) {
        return url;
      }
    }
    return '';
  }

  String _imgUrl(dom.Element? img) {
    if (img == null) return '';
    final dataSrc = img.attributes['data-src']?.trim() ?? '';
    if (dataSrc.isNotEmpty) return dataSrc;
    final src = img.attributes['src']?.trim() ?? '';
    if (src.isNotEmpty && !src.startsWith('data:')) return src;
    return '';
  }

  /// TopListParser: gallery entries are `.tun > a` links (title only,
  /// no cover/category on toplist.php); other sections link to
  /// uploaders/tags and are filtered out by the /g/ pattern.
  List<Gallery> _parseTopList(dom.Document doc) {
    final galleries = <Gallery>[];
    final seen = <String>{};
    for (final anchor in doc.querySelectorAll('.tun a[href*="/g/"]')) {
      final href = anchor.attributes['href'] ?? '';
      final match = _galleryRe.firstMatch(href);
      if (match == null) continue;
      final id = match.group(1)!;
      if (!seen.add(id)) continue;
      final title = anchor.text.trim();
      if (title.isEmpty) continue;
      galleries.add(Gallery(
        id: id,
        token: match.group(2)!,
        title: title,
        coverUrl: '',
        url: '${_storage.baseUrl}/g/$id/${match.group(2)}/',
      ));
    }
    if (galleries.isEmpty) {
      throw EhApiException('未解析到排行榜：页面结构异常，或需要登录 Cookie');
    }
    return galleries;
  }

  Future<GalleryDetail> fetchDetail(Gallery gallery) async {
    final doc = await _get(gallery.url);
    final title = doc.querySelector('#gn')?.text.trim() ?? gallery.title;
    var cover = _imgUrl(doc.querySelector('#gd1 img'));
    if (cover.isEmpty) cover = gallery.coverUrl;
    final category =
        doc.querySelector('#gdc .cs, #gdc div')?.text.trim() ??
            gallery.category;

    var language = '';
    var fileSize = '';
    var pages = gallery.pages;
    for (final row in doc.querySelectorAll('#gdd tr')) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 2) continue;
      final label = cells[0].text.trim().toLowerCase();
      final value = cells[1].text.trim();
      if (label.startsWith('language')) language = value;
      if (label.startsWith('file size')) fileSize = value;
      if (label.startsWith('length')) {
        pages = int.tryParse(RegExp(r'\d+').firstMatch(value)?.group(0) ?? '') ??
            pages;
      }
    }

    final tagGroups = <String, List<String>>{};
    for (final row in doc.querySelectorAll('#taglist tr')) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 2) continue;
      final ns = cells[0].text.trim().replaceAll(':', '');
      final tags = cells[1]
          .querySelectorAll('a')
          .map((a) => a.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (ns.isNotEmpty && tags.isNotEmpty) tagGroups[ns] = tags;
    }

    final thumbs = <String>[];
    final pageUrls = <String>[];
    for (final anchor in doc.querySelectorAll('#gdt a[href*="/s/"]')) {
      final href = anchor.attributes['href'] ?? '';
      if (href.isEmpty) continue;
      pageUrls.add(href.startsWith('http') ? href : '${_storage.baseUrl}$href');
      final src = _imgUrl(anchor.querySelector('img'));
      if (src.isNotEmpty) thumbs.add(src);
    }

    return GalleryDetail(
      gallery: Gallery(
        id: gallery.id,
        token: gallery.token,
        title: title,
        coverUrl: cover,
        url: gallery.url,
        category: category,
        uploader: gallery.uploader,
        pages: pages,
        posted: gallery.posted,
        tags: tagGroups.values.expand((e) => e).toList(),
      ),
      thumbUrls: thumbs,
      pageUrls: pageUrls,
      tagGroups: tagGroups,
      language: language,
      fileSize: fileSize,
    );
  }

  /// Resolves one image-page URL (/s/...) to the direct image URL.
  Future<String> fetchImageUrl(String pageUrl) async {
    final doc = await _get(pageUrl);
    final src = _imgUrl(doc.querySelector('#img'));
    if (src.isEmpty) throw EhApiException('未解析到图片地址');
    return src;
  }
}
