import 'package:dio/dio.dart';

/// 认证拦截器 - Cookie-based 认证
/// 服务端使用 session/cookie 管理认证状态，CookieManager 自动处理 cookie 的
/// 存储和发送。此拦截器负责处理认证失败（如 session 过期）的场景。
class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Cookie 由 CookieManager 自动注入，无需手动处理
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // 检查响应是否为登录页面的 HTML（session 过期被重定向到登录页）
    // 仅当 <title> 标签内包含"登录"时才判定为 session 过期，
    // 避免误判正常页面（如 profile 页面中包含"退出登录"文字）
    final data = response.data;
    if (data is String) {
      final titleRegex = RegExp(r'<title>([^<]*)</title>');
      final match = titleRegex.firstMatch(data);
      final titleText = match?.group(1) ?? '';
      if (titleText.contains('登录') && !titleText.contains('个人')) {
        // Session 过期，服务端返回了登录页 HTML
        handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: 'Session expired',
          ),
        );
        return;
      }
    }
    handler.next(response);
  }
}
