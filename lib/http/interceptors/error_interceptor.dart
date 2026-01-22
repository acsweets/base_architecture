import 'package:dio/dio.dart';
import '../http_exception.dart';

/// 错误处理拦截器
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    HttpException exception;

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        exception = TimeoutException();
        break;
      case DioExceptionType.connectionError:
        exception = NetworkException();
        break;
      case DioExceptionType.badResponse:
        exception = _handleStatusCode(
          err.response?.statusCode,
          err.response?.data,
        );
        break;
      case DioExceptionType.cancel:
        exception = HttpException(message: '请求已取消');
        break;
      default:
        exception = HttpException(message: err.message ?? '未知错误');
    }

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: exception,
        type: err.type,
        response: err.response,
      ),
    );
  }

  HttpException _handleStatusCode(int? statusCode, dynamic data) {
    switch (statusCode) {
      case 400:
        return HttpException(code: 400, message: '请求参数错误');
      case 401:
        return UnauthorizedException();
      case 403:
        return HttpException(code: 403, message: '拒绝访问');
      case 404:
        return HttpException(code: 404, message: '请求地址不存在');
      case 500:
      case 502:
      case 503:
        return ServerException(code: statusCode);
      default:
        return HttpException(code: statusCode, message: '请求失败');
    }
  }
}
