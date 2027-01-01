import 'gallery.dart';

class GalleryDetail {
  const GalleryDetail({
    required this.gallery,
    required this.thumbUrls,
    required this.pageUrls,
    this.tagGroups = const {},
    this.language = '',
    this.fileSize = '',
  });

  final Gallery gallery;
  final List<String> thumbUrls;

  /// Links to individual image pages (/s/...), opened by the reader.
  final List<String> pageUrls;
  final Map<String, List<String>> tagGroups;
  final String language;
  final String fileSize;
}
