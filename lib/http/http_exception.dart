/// HTTP 异常基类
///
/// [code] 用于程序判断错误类型，[message] 是给用户看的提示文案。
/// 网络层提供默认中文 message 作为兜底，UI 层可根据 code 做国际化翻译覆盖。
class HttpException implements Exception {
  final int? code;
  final String message;
  final dynamic data;

  HttpException({this.code, required this.message, this.data});

  @override
  String toString() => 'HttpException: [$code] $message';
}

/// 网络异常（无网络连接、DNS 解析失败等）
class NetworkException extends HttpException {
  NetworkException({super.message = '网络连接失败，请检查网络'});
}

/// 超时异常
class TimeoutException extends HttpException {
  TimeoutException({super.message = '请求超时，请稍后重试'});
}

/// 服务器异常（5xx）
class ServerException extends HttpException {
  ServerException({super.code, super.message = '服务器异常'});
}

/// 未授权异常（401）
class UnauthorizedException extends HttpException {
  UnauthorizedException({super.message = '登录已过期，请重新登录'}) : super(code: 401);
}
