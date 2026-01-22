import 'package:dio/dio.dart';
import '../../services/storage_manager.dart';

/// 认证拦截器 - 自动注入 Token
class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // 从本地存储获取 token
    final token = StorageManager.instance.getString(StorageKeys.token);

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }
}
