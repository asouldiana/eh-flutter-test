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

/// Minimal E-Hentai / ExHentai HTML client (EhViewer-style content layer).
class EhApi {
  EhApi._();
  static final EhApi instance = EhApi._();

  final _storage = StorageService.instance;

  Map<String, String> get _headers => {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/126.0 Safari/537.36',
        if (_storage.cookie.isNotEmpty) 'Cookie': _storage.cookie,
      };

  Future<dom.Document> _get(String url) async {
    final response = await http
        .get(Uri.parse(url), headers: _headers)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw EhApiException('请求失败：HTTP ${response.statusCode}');
    }
    if (response.body.contains('Your IP address has been temporarily banned')) {
      throw EhApiException('IP 被临时封禁，请稍后再试');
    }
    return html_parser.parse(response.body);
  }

  static final _galleryRe = RegExp(r'/g/(\d+)/([0-9a-f]+)/?');

  /// Front page / search. [categoryBits] follows the site's f_cats bitmask
  /// (0 = all categories).
  Future<List<Gallery>> fetchGalleries({
    String query = '',
    int page = 0,
    int categoryBits = 0,
    String path = '/',
  }) async {
    final params = <String, String>{
      'page': '$page',
      if (query.isNotEmpty) 'f_search': query,
      if (categoryBits != 0) 'f_cats': '$categoryBits',
    };
    final uri = Uri.parse('${_storage.baseUrl}$path')
        .replace(queryParameters: params);
    final doc = await _get(uri.toString());
    return _parseGalleryList(doc);
  }

  List<Gallery> _parseGalleryList(dom.Document doc) {
    final galleries = <Gallery>[];
    final seen = <String>{};
    // Compact list rows (table.itg.gltc) and thumbnail grid (.gl1t) both
    // contain a /g/<id>/<token>/ anchor wrapping the cover image.
    for (final anchor in doc.querySelectorAll('a[href*="/g/"]')) {
      final href = anchor.attributes['href'] ?? '';
      final match = _galleryRe.firstMatch(href);
      if (match == null) continue;
      final id = match.group(1)!;
      if (!seen.add(id)) continue;

      dom.Element? row = anchor;
      for (var i = 0; i < 6 && row != null; i++) {
        if (row.localName == 'tr' || row.classes.contains('gl1t')) break;
        row = row.parent;
      }
      final scope = row ?? anchor;

      final img = scope.querySelector('img');
      final cover = img?.attributes['data-src'] ??
          img?.attributes['src'] ??
          anchor.querySelector('img')?.attributes['src'] ??
          '';
      final title = scope.querySelector('.glink')?.text.trim() ??
          img?.attributes['title']?.trim() ??
          anchor.text.trim();
      if (title.isEmpty) continue;

      final category =
          scope.querySelector('.glcat, .cn, .cs')?.text.trim() ?? '';
      final pagesText = scope.text;
      final pagesMatch = RegExp(r'(\d+)\s*pages').firstMatch(pagesText);

      galleries.add(Gallery(
        id: id,
        token: match.group(2)!,
        title: title,
        coverUrl: cover,
        url: '${_storage.baseUrl}/g/$id/${match.group(2)}/',
        category: category,
        pages: int.tryParse(pagesMatch?.group(1) ?? '') ?? 0,
        tags: scope
            .querySelectorAll('.gt, .gtl')
            .map((e) => e.text.trim())
            .where((t) => t.isNotEmpty)
            .toList(),
      ));
    }
    return galleries;
  }

  Future<GalleryDetail> fetchDetail(Gallery gallery) async {
    final doc = await _get(gallery.url);
    final title = doc.querySelector('#gn')?.text.trim() ?? gallery.title;
    final cover = doc.querySelector('#gd1 img')?.attributes['src'] ??
        gallery.coverUrl;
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
      final img = anchor.querySelector('img');
      final src = img?.attributes['src'] ?? '';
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
    final src = doc.querySelector('#img')?.attributes['src'] ?? '';
    if (src.isEmpty) throw EhApiException('未解析到图片地址');
    return src;
  }
}
