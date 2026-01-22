import 'package:flutter/material.dart';
import '../services/storage_manager.dart';

/// 主题颜色
enum ThemeColor { blue, green }

/// 主题模式
enum ThemeBrightness { light, dark, system }

/// 主题管理
class ThemeProvider extends ChangeNotifier {
  ThemeColor _themeColor = ThemeColor.blue;
  ThemeBrightness _themeBrightness = ThemeBrightness.system;

  ThemeColor get themeColor => _themeColor;
  ThemeBrightness get themeBrightness => _themeBrightness;

  /// 获取主题色
  Color get primaryColor {
    switch (_themeColor) {
      case ThemeColor.blue:
        return Colors.blue;
      case ThemeColor.green:
        return Colors.green;
    }
  }

  /// 亮色主题
  ThemeData get lightTheme => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    ),
    useMaterial3: true,
  );

  /// 暗色主题
  ThemeData get darkTheme => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );

  /// 主题模式
  ThemeMode get themeMode {
    switch (_themeBrightness) {
      case ThemeBrightness.light:
        return ThemeMode.light;
      case ThemeBrightness.dark:
        return ThemeMode.dark;
      case ThemeBrightness.system:
        return ThemeMode.system;
    }
  }

  /// 初始化
  Future<void> init() async {
    final colorIndex = StorageManager.instance.getInt(StorageKeys.theme) ?? 0;
    final brightnessIndex =
        StorageManager.instance.getInt('theme_brightness') ?? 2;
    _themeColor = ThemeColor.values[colorIndex];
    _themeBrightness = ThemeBrightness.values[brightnessIndex];
  }

  /// 设置主题颜色
  Future<void> setThemeColor(ThemeColor color) async {
    _themeColor = color;
    await StorageManager.instance.setInt(StorageKeys.theme, color.index);
    notifyListeners();
  }

  /// 设置主题模式
  Future<void> setThemeBrightness(ThemeBrightness brightness) async {
    _themeBrightness = brightness;
    await StorageManager.instance.setInt('theme_brightness', brightness.index);
    notifyListeners();
  }
}
