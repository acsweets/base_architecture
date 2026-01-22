/// HTTP 异常
class HttpException implements Exception {
  final int? code;
  final String message;
  final dynamic data;

  HttpException({this.code, required this.message, this.data});

  @override
  String toString() => 'HttpException: [$code] $message';
}

/// 网络异常
class NetworkException extends HttpException {
  NetworkException({String message = '网络连接失败，请检查网络'}) : super(message: message);
}

/// 超时异常
class TimeoutException extends HttpException {
  TimeoutException({String message = '请求超时，请稍后重试'}) : super(message: message);
}

/// 服务器异常
class ServerException extends HttpException {
  ServerException({int? code, String message = '服务器异常'})
    : super(code: code, message: message);
}

/// 未授权异常
class UnauthorizedException extends HttpException {
  UnauthorizedException({String message = '登录已过期，请重新登录'})
    : super(code: 401, message: message);
}
