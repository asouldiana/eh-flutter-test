import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Downloads chapter/page images into app-private storage:
/// <documents>/downloads/<source>_<id>/001.jpg ...
/// Existing files are skipped, so re-running resumes instead of
/// starting over. Progress is reported as (done, total).
class DownloadService {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  Future<Directory> _dir(String sourceId, String id) async {
    final docs = await getApplicationDocumentsDirectory();
    final safe = '${sourceId}_$id'.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final dir = Directory('${docs.path}/downloads/$safe');
    await dir.create(recursive: true);
    return dir;
  }

  Future<int> downloadImages(
    String sourceId,
    String id,
    List<String> urls, {
    void Function(int done, int total)? onProgress,
  }) async {
    final dir = await _dir(sourceId, id);
    var done = 0;
    for (var i = 0; i < urls.length; i++) {
      final ext = urls[i].contains('.png')
          ? 'png'
          : urls[i].contains('.webp')
              ? 'webp'
              : 'jpg';
      final file =
          File('${dir.path}/${(i + 1).toString().padLeft(3, '0')}.$ext');
      if (!await file.exists() || await file.length() == 0) {
        final resp = await http
            .get(Uri.parse(urls[i]))
            .timeout(const Duration(seconds: 30));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          await file.writeAsBytes(resp.bodyBytes);
        }
      }
      done++;
      onProgress?.call(done, urls.length);
    }
    return done;
  }

  Future<List<String>> downloadedChapters() async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}/downloads');
    if (!await root.exists()) return [];
    return root
        .listSync()
        .whereType<Directory>()
        .map((d) => d.path.split('/').last)
        .toList()
      ..sort();
  }
}
