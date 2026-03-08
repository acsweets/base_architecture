import 'http_client.dart';

/// HTTP 配置
class HttpConfig {
  static String _baseUrl = 'https://xsgshmf.net:5566';

  /// 基础 URL
  static String get baseUrl => _baseUrl;

  /// 设置基础 URL（仅 Debug 模式使用）
  static void setBaseUrl(String url) {
    _baseUrl = url;
    HttpClient.instance.dio.options.baseUrl = url;
  }

  /// 连接超时时间
  static const Duration connectTimeout = Duration(seconds: 60);

  /// 接收超时时间（/api/read 等接口响应较大，需要较长等待时间）
  static const Duration receiveTimeout = Duration(seconds: 120);

  /// 发送超时时间
  static const Duration sendTimeout = Duration(seconds: 60);

  /// 默认请求头
  /// Accept 使用 */* 与网页端保持一致，避免服务端因 Accept 差异返回不同结果
  static const Map<String, dynamic> headers = {
    'Content-Type': 'application/json',
    'Accept': '*/*',
  };

  /// 是否开启日志
  static const bool enableLog = true;
}
