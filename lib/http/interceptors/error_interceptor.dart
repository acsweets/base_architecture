import 'package:dio/dio.dart';
import '../http_exception.dart';

/// 错误处理拦截器
///
/// 职责单一：将 DioException 转换为语义化的 HttpException，
/// 不做任何 UI 操作（Toast、弹窗等）。
/// 错误信息的展示由调用方（Controller / Page）决定。
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = _mapToHttpException(err);

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: exception,
        type: err.type,
        response: err.response,
      ),
    );
  }

  /// 将 DioException 映射为具体的 HttpException 子类
  HttpException _mapToHttpException(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException();
      case DioExceptionType.connectionError:
        return NetworkException();
      case DioExceptionType.badResponse:
        return _fromStatusCode(err.response?.statusCode, err.response?.data);
      case DioExceptionType.cancel:
        return HttpException(message: '请求已取消');
      default:
        return HttpException(message: err.message ?? '未知错误');
    }
  }

  /// 从 HTTP 状态码构造 HttpException，优先使用后端返回的 message
  HttpException _fromStatusCode(int? statusCode, dynamic data) {
    // 尝试从后端响应体中提取错误信息
    final serverMsg = _extractServerMessage(data);

    switch (statusCode) {
      case 400:
        return HttpException(code: 400, message: serverMsg ?? '请求参数错误');
      case 401:
        return UnauthorizedException(message: serverMsg ?? '登录已过期，请重新登录');
      case 403:
        return HttpException(code: 403, message: serverMsg ?? '拒绝访问');
      case 404:
        return HttpException(code: 404, message: serverMsg ?? '请求地址不存在');
      case 500:
      case 502:
      case 503:
        return ServerException(code: statusCode, message: serverMsg ?? '服务器异常');
      default:
        return HttpException(code: statusCode, message: serverMsg ?? '请求失败');
    }
  }

  /// 从后端响应体中提取错误信息
  String? _extractServerMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final msg = data['msg'] ?? data['message'];
      if (msg is String && msg.isNotEmpty) {
        return msg;
      }
    }
    return null;
  }
}
