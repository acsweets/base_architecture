import 'package:flutter/material.dart';
import '../services/storage_manager.dart';

/// 语言管理
class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('zh');
  Locale get locale => _locale;

  /// 支持的语言列表
  static const supportedLocales = [Locale('zh'), Locale('en')];

  /// 初始化
  Future<void> init() async {
    final langCode = StorageManager.instance.getString(StorageKeys.language);
    if (langCode != null) {
      _locale = Locale(langCode);
    }
  }

  /// 切换语言
  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    await StorageManager.instance.setString(
      StorageKeys.language,
      locale.languageCode,
    );
    notifyListeners();
  }
}
