import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 基于 SharedPreferences 的轻量持久化。
/// 所有值以 JSON 字符串存储，读取失败时返回 null，不阻塞启动。
class Storage {
  Storage(this._prefs);

  final SharedPreferences _prefs;

  static Future<Storage> create() async =>
      Storage(await SharedPreferences.getInstance());

  static const String kSettings = 'swt.settings';
  static const String kCities = 'swt.cities';
  static const String kSelectedCity = 'swt.selectedCity';
  static const String kWeatherCache = 'swt.weatherCache';
  static const String kEvents = 'swt.events';
  static const String kAlarms = 'swt.alarms';
  static const String kWorldClocks = 'swt.worldClocks';
  static const String kCountdowns = 'swt.countdowns';
  static const String kChristmasTree = 'swt.christmasTree';
  static const String kInitialized = 'swt.initialized';

  dynamic readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String key, Object? value) async {
    if (value == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, jsonEncode(value));
    }
  }

  bool get initialized => _prefs.getBool(kInitialized) ?? false;

  Future<void> markInitialized() => _prefs.setBool(kInitialized, true);
}
