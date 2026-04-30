import 'http_client.dart';
import '../config/env_config.dart';
import '../services/storage_manager.dart';
import '../utils/log_util.dart';

/// HTTP 配置
class HttpConfig {
  /// 运行时 baseUrl，默认从 EnvConfig 读取编译期注入的值
  static String _baseUrl = EnvConfig.baseUrl;

  /// 基础 URL
  static String get baseUrl => _baseUrl;

  /// 修改 baseUrl 并重建 HttpClient 实例。
  ///
  /// 会同时持久化到本地存储，下次启动自动恢复。
  /// 重建实例确保拦截器等配置完整刷新，不会出现新旧配置混用。
  static void setBaseUrl(String url) {
    if (url == _baseUrl) return;

    final oldUrl = _baseUrl;
    _baseUrl = url;

    // 持久化，下次启动自动恢复
    StorageManager.instance.setString(StorageKeys.baseUrl, url);

    // 重建 HttpClient 单例，下次访问 instance 时会用新 baseUrl 创建
    HttpClient.resetInstance();

    Log.i('🔄 BaseUrl changed: $oldUrl → $url');
  }

  /// 重置 baseUrl 为当前环境的默认值，并清除本地覆盖
  static void resetBaseUrl() {
    StorageManager.instance.remove(StorageKeys.baseUrl);
    final oldUrl = _baseUrl;
    _baseUrl = EnvConfig.baseUrl;
    HttpClient.resetInstance();
    Log.i('🔄 BaseUrl reset to default: $oldUrl → $_baseUrl');
  }

  /// 从本地存储恢复 baseUrl（在 AppInit 中调用）
  ///
  /// 仅在非生产环境下恢复本地覆盖值，生产环境始终使用编译期注入的值。
  static void restoreBaseUrl() {
    if (EnvConfig.isProd) return;

    final saved = StorageManager.instance.getString(StorageKeys.baseUrl);
    if (saved != null && saved.isNotEmpty) {
      _baseUrl = saved;
      Log.i('🔄 BaseUrl restored from local: $saved');
    }
  }

  /// 连接超时时间
  static const Duration connectTimeout = Duration(seconds: 30);

  /// 接收超时时间
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// 发送超时时间
  static const Duration sendTimeout = Duration(seconds: 30);

  /// 默认请求头
  static const Map<String, dynamic> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// 是否开启日志（从环境配置读取）
  static bool get enableLog => EnvConfig.enableLog;

  /// 成功状态码集合，可根据后端约定修改
  static Set<int> successCodes = {0, 200};

  /// 判断是否为成功码
  static bool isSuccessCode(int code) => successCodes.contains(code);
}
