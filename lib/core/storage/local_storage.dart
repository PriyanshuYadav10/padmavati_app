import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper over SharedPreferences for all local persistence
/// (passcode settings + message templates). Kept local-only by design.
class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<LocalStorage> init() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalStorage(prefs);
  }

  bool getBool(String key, {bool defaultValue = false}) =>
      _prefs.getBool(key) ?? defaultValue;

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);

  List<String> getStringList(String key, {List<String> defaultValue = const []}) {
    final raw = _prefs.getString(key);
    if (raw == null) return defaultValue;
    try {
      return (jsonDecode(raw) as List).cast<String>();
    } catch (_) {
      return defaultValue;
    }
  }

  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setString(key, jsonEncode(value));
}
