import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// 存储管理单例
class StorageManager {
  static StorageManager? _instance;
  static SharedPreferences? _prefs;

  StorageManager._internal();

  static StorageManager get instance {
    _instance ??= StorageManager._internal();
    return _instance!;
  }

  /// 初始化（必须在 main 中调用）
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _sp {
    if (_prefs == null) {
      throw Exception('StorageManager 未初始化，请先调用 StorageManager.init()');
    }
    return _prefs!;
  }

  // ==================== String ====================

  Future<bool> setString(String key, String value) => _sp.setString(key, value);

  String? getString(String key) => _sp.getString(key);

  // ==================== Int ====================

  Future<bool> setInt(String key, int value) => _sp.setInt(key, value);

  int? getInt(String key) => _sp.getInt(key);

  // ==================== Double ====================

  Future<bool> setDouble(String key, double value) => _sp.setDouble(key, value);

  double? getDouble(String key) => _sp.getDouble(key);

  // ==================== Bool ====================

  Future<bool> setBool(String key, bool value) => _sp.setBool(key, value);

  bool? getBool(String key) => _sp.getBool(key);

  // ==================== StringList ====================

  Future<bool> setStringList(String key, List<String> value) =>
      _sp.setStringList(key, value);

  List<String>? getStringList(String key) => _sp.getStringList(key);

  // ==================== JSON Object ====================

  Future<bool> setJson(String key, Map<String, dynamic> value) =>
      _sp.setString(key, json.encode(value));

  Map<String, dynamic>? getJson(String key) {
    final str = _sp.getString(key);
    if (str == null) return null;
    return json.decode(str) as Map<String, dynamic>;
  }

  // ==================== 通用方法 ====================

  /// 是否包含某个 key
  bool containsKey(String key) => _sp.containsKey(key);

  /// 删除指定 key
  Future<bool> remove(String key) => _sp.remove(key);

  /// 清空所有数据
  Future<bool> clear() => _sp.clear();

  /// 获取所有 keys
  Set<String> getKeys() => _sp.getKeys();
}

/// 存储 Key 常量
class StorageKeys {
  static const String token = 'token';
  static const String user = 'user';
  static const String isFirstLaunch = 'is_first_launch';
  static const String isLoggedIn = 'is_logged_in';
  static const String theme = 'theme';
  static const String language = 'language';
  static const String baseUrl = 'base_url';
}
