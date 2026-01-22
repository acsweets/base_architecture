import 'http_client.dart';

/// HTTP 配置
class HttpConfig {
  static String _baseUrl = 'https://api.example.com';

  /// 基础 URL
  static String get baseUrl => _baseUrl;

  /// 设置基础 URL（仅 Debug 模式使用）
  static void setBaseUrl(String url) {
    _baseUrl = url;
    HttpClient.instance.dio.options.baseUrl = url;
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

  /// 是否开启日志
  static const bool enableLog = true;
}
