import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gallery.dart';

class FavoritesService {
  FavoritesService._();
  static final FavoritesService instance = FavoritesService._();

  static const _key = 'favorites';

  Future<List<Gallery>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Gallery.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> isFavorite(String id, {String sourceId = 'eh'}) async =>
      (await load()).any((g) => g.favoriteKey == '$sourceId:$id');

  /// Returns true when the gallery is a favorite after the toggle.
  Future<bool> toggle(Gallery gallery) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();
    final exists = list.any((g) => g.favoriteKey == gallery.favoriteKey);
    if (exists) {
      list.removeWhere((g) => g.favoriteKey == gallery.favoriteKey);
    } else {
      list.insert(0, gallery);
    }
    await prefs.setString(
      _key,
      jsonEncode(list.map((g) => g.toJson()).toList()),
    );
    return !exists;
  }

  /// Merge account (server-side) favorites into local favorites after login.
  ///
  /// Union by `sourceId:id`: everything already saved locally is kept
  /// exactly as-is (local records are never dropped or overwritten),
  /// account items not present locally are appended. Returns how many
  /// new items were added. Safe to call repeatedly (idempotent).
  Future<int> mergeAccountFavorites(List<Gallery> accountItems) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();
    final seen = list.map((g) => g.favoriteKey).toSet();
    var added = 0;
    for (final item in accountItems) {
      if (item.id.isEmpty || seen.contains(item.favoriteKey)) continue;
      seen.add(item.favoriteKey);
      list.add(item);
      added++;
    }
    if (added > 0) {
      await prefs.setString(
        _key,
        jsonEncode(list.map((g) => g.toJson()).toList()),
      );
    }
    return added;
  }
}
