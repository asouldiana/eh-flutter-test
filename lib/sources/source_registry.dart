import '../app_config.dart';
import 'eh_source.dart';
import 'jmcomic_source.dart';
import 'picacg_source.dart';
import 'source.dart';
import 'web_manga_source.dart';

/// All built-in extension sources. Add a site = add one entry here.
class SourceRegistry {
  SourceRegistry._();
  /// Built-in sources, no rules/plugins to add: EH always, plus only
  /// 禁漫天堂 and picACG. The 3rd build adds the web-manga source.
  static final List<MangaSource> all = [
    EhSource(),
    JmComicSource(),
    PicacgSource(),
    if (kIsGod3rd) WebMangaSource(),
  ];

  static MangaSource? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}
