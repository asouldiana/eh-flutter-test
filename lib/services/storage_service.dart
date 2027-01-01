import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/key_bindings.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SharedPreferences? _prefs;

  /// Current theme choice; MaterialApp listens and rebuilds on change.
  /// Defaults to light until the user picks dark in Settings.
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    themeModeNotifier.value =
        _prefs?.getString('themeMode') == 'dark'
            ? ThemeMode.dark
            : ThemeMode.light;
  }

  ThemeMode get themeMode => themeModeNotifier.value;

  Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    await _prefs?.setString(
        'themeMode', mode == ThemeMode.dark ? 'dark' : 'light');
  }

  String get cookie => _prefs?.getString('cookie') ?? '';
  Future<void> setCookie(String value) async =>
      _prefs?.setString('cookie', value.trim());

  bool get useExhentai => _prefs?.getBool('useExhentai') ?? false;
  Future<void> setUseExhentai(bool value) async =>
      _prefs?.setBool('useExhentai', value);

  String get baseUrl =>
      useExhentai ? 'https://exhentai.org' : 'https://e-hentai.org';

  KeyBindings get keyBindings =>
      KeyBindings.decode(_prefs?.getString('keyBindings'));

  Future<void> setKeyBindings(KeyBindings bindings) async =>
      _prefs?.setString('keyBindings', bindings.encode());
}
