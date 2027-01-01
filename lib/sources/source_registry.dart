import 'eh_source.dart';
import 'jmcomic_source.dart';
import 'picacg_source.dart';
import 'source.dart';

/// All built-in extension sources. Add a site = add one entry here.
class SourceRegistry {
  SourceRegistry._();
  static final List<MangaSource> all = [
    EhSource(),
    JmComicSource(),
    PicacgSource(),
  ];

  static MangaSource? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}
