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

  Future<bool> isFavorite(String id) async =>
      (await load()).any((g) => g.id == id);

  /// Returns true when the gallery is a favorite after the toggle.
  Future<bool> toggle(Gallery gallery) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();
    final exists = list.any((g) => g.id == gallery.id);
    if (exists) {
      list.removeWhere((g) => g.id == gallery.id);
    } else {
      list.insert(0, gallery);
    }
    await prefs.setString(
      _key,
      jsonEncode(list.map((g) => g.toJson()).toList()),
    );
    return !exists;
  }
}
