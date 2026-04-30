/// 环境类型
enum Env {
  dev,
  staging,
  prod;

  /// 从字符串解析环境类型
  static Env fromString(String value) {
    return Env.values.firstWhere((e) => e.name == value, orElse: () => Env.dev);
  }
}

/// 环境配置
///
/// 通过 `--dart-define` 或 `--dart-define-from-file` 注入编译期常量。
///
/// 使用方式：
/// ```bash
/// # 方式一：逐个指定
/// flutter run --dart-define=ENV=dev --dart-define=BASE_URL=https://dev-api.example.com
///
/// # 方式二：从文件读取（推荐）
/// flutter run --dart-define-from-file=env/dev.json
/// ```
class EnvConfig {
  EnvConfig._();

  // ==================== 编译期常量 ====================

  /// 当前环境（dev / staging / prod）
  static const String _env = String.fromEnvironment('ENV', defaultValue: 'dev');

  /// API 基础地址
  static const String _baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://dev-api.example.com',
  );

  /// 应用名称
  static const String _appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Base Architecture Dev',
  );

  /// 是否启用日志
  static const bool _enableLog = bool.fromEnvironment(
    'ENABLE_LOG',
    defaultValue: true,
  );

  /// 是否启用性能监控
  static const bool _enablePerformance = bool.fromEnvironment(
    'ENABLE_PERFORMANCE',
    defaultValue: false,
  );

  // ==================== 公开访问器 ====================

  /// 当前环境
  static Env get env => Env.fromString(_env);

  /// 环境名称
  static String get envName => _env;

  /// API 基础地址
  static String get baseUrl => _baseUrl;

  /// 应用名称
  static String get appName => _appName;

  /// 是否启用日志
  static bool get enableLog => _enableLog;

  /// 是否启用性能监控
  static bool get enablePerformance => _enablePerformance;

  // ==================== 便捷判断 ====================

  /// 是否为开发环境
  static bool get isDev => env == Env.dev;

  /// 是否为预发布环境
  static bool get isStaging => env == Env.staging;

  /// 是否为生产环境
  static bool get isProd => env == Env.prod;

  /// 是否允许调试功能（dev 和 staging 允许）
  static bool get isDebugAllowed => !isProd;

  /// 打印当前环境信息
  static String get summary =>
      '''
┌─────────────────────────────────
│ ENV:         $envName
│ BASE_URL:    $baseUrl
│ APP_NAME:    $appName
│ ENABLE_LOG:  $enableLog
│ ENABLE_PERF: $enablePerformance
└─────────────────────────────────''';
}
