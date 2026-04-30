import 'package:flutter/material.dart';
import '../services/storage_manager.dart';
import '../services/user_manager.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../http/http.dart';
import '../router/app_router.dart';
import '../router/routes.dart';
import 'error_handler.dart';

/// 应用初始化管理
class AppInit {
  AppInit._();

  static ThemeProvider? _themeProvider;
  static LocaleProvider? _localeProvider;

  static ThemeProvider get themeProvider => _themeProvider!;
  static LocaleProvider get localeProvider => _localeProvider!;

  /// 初始化所有服务
  static Future<void> init() async {
    // 确保 Flutter 绑定初始化
    WidgetsFlutterBinding.ensureInitialized();

    // 0. 初始化全局异常捕获（必须在bindng之后、业务逻辑之前）
    GlobalErrorHandler.init();

    // 1. 先初始化存储（其他服务依赖它）
    await StorageManager.init();

    // 2. 恢复 baseUrl（必须在 HTTP 请求之前、存储初始化之后）
    HttpConfig.restoreBaseUrl();

    // 3. 并行初始化无依赖的服务
    await Future.wait([
      _initThemeProvider(),
      _initLocaleProvider(),
      _initUserManager(),
    ]);

    // 4. 配置全局回调
    _setupGlobalCallbacks();
  }

  static Future<void> _initThemeProvider() async {
    _themeProvider = ThemeProvider();
    await _themeProvider!.init();
  }

  static Future<void> _initLocaleProvider() async {
    _localeProvider = LocaleProvider();
    await _localeProvider!.init();
  }

  static Future<void> _initUserManager() async {
    await UserManager.instance.init();
  }

  /// 配置全局回调
  static void _setupGlobalCallbacks() {
    // Token 过期回调
    CodeHandler.instance.onTokenExpired = () async {
      await UserManager.instance.logout();
      AppRouter.router.go(Routes.login);
    };
  }
}
