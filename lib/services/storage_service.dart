import 'package:shared_preferences/shared_preferences.dart';

import '../models/key_bindings.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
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
