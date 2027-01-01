class Gallery {
  const Gallery({
    required this.id,
    required this.token,
    required this.title,
    required this.coverUrl,
    required this.url,
    this.category = '',
    this.uploader = '',
    this.pages = 0,
    this.posted = '',
    this.tags = const [],
    this.sourceId = 'eh',
  });

  final String id;
  final String token;
  final String title;
  final String coverUrl;
  final String url;
  final String category;
  final String uploader;
  final int pages;
  final String posted;
  final List<String> tags;

  /// Which extension source this came from ('eh' = built-in E-Hentai).
  final String sourceId;

  /// Identity for favorite de-duplication: same id on different
  /// sources is a different comic.
  String get favoriteKey => '$sourceId:$id';

  Map<String, dynamic> toJson() => {
        'id': id,
        'token': token,
        'title': title,
        'coverUrl': coverUrl,
        'url': url,
        'category': category,
        'uploader': uploader,
        'pages': pages,
        'posted': posted,
        'tags': tags,
        'sourceId': sourceId,
      };

  factory Gallery.fromJson(Map<String, dynamic> json) => Gallery(
        id: json['id'] as String? ?? '',
        token: json['token'] as String? ?? '',
        title: json['title'] as String? ?? '',
        coverUrl: json['coverUrl'] as String? ?? '',
        url: json['url'] as String? ?? '',
        category: json['category'] as String? ?? '',
        uploader: json['uploader'] as String? ?? '',
        pages: json['pages'] as int? ?? 0,
        posted: json['posted'] as String? ?? '',
        tags: (json['tags'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        sourceId: json['sourceId'] as String? ?? 'eh',
      );
}
