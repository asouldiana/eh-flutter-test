import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gallery.dart';

class HistoryEntry {
  const HistoryEntry(
      {required this.gallery, required this.page, required this.total});
  final Gallery gallery;
  final int page;
  final int total;
}

/// Local reading history + progress, newest first, capped at 100.
class HistoryService {
  HistoryService._();
  static final HistoryService instance = HistoryService._();
  static const _key = 'reading_history_v1';

  Future<void> record(Gallery gallery, int page, int total) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await list();
    entries.removeWhere((e) => e.gallery.favoriteKey == gallery.favoriteKey);
    entries.insert(
        0, HistoryEntry(gallery: gallery, page: page, total: total));
    final trimmed = entries.take(100).toList();
    await prefs.setString(
        _key,
        jsonEncode([
          for (final e in trimmed)
            {'g': e.gallery.toJson(), 'p': e.page, 't': e.total}
        ]));
  }

  Future<List<HistoryEntry>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in decoded)
          HistoryEntry(
            gallery:
                Gallery.fromJson((e as Map)['g'] as Map<String, dynamic>),
            page: (e['p'] as num?)?.toInt() ?? 0,
            total: (e['t'] as num?)?.toInt() ?? 0,
          )
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
