import 'package:dio/dio.dart';
import '../../utils/log_util.dart';

/// 请求重试拦截器
///
/// 对网络超时、连接错误、5xx 服务端错误自动重试。
/// 使用递增延迟策略（1s, 2s, 3s...），避免瞬间大量重试冲击服务端。
///
/// 不重试的情况：
/// - 请求已被 cancel（用户主动取消或页面退出）
/// - 4xx 客户端错误（参数错误、401、403 等，重试没意义）
/// - 已达到最大重试次数
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(seconds: 1),
  });

  final Dio dio;

  /// 最大重试次数
  final int maxRetries;

  /// 基础重试延迟，实际延迟 = retryDelay * (retryCount + 1)
  final Duration retryDelay;

  static const _retryCountKey = '_retryCount';

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final retryCount = err.requestOptions.extra[_retryCountKey] as int? ?? 0;

    if (!_shouldRetry(err) || retryCount >= maxRetries) {
      handler.next(err);
      return;
    }

    final nextCount = retryCount + 1;
    final delay = retryDelay * nextCount;

    Log.w(
      '🔄 [Retry] 第 $nextCount 次重试 '
      '${err.requestOptions.method} ${err.requestOptions.uri} '
      '(${err.type.name}, 延迟 ${delay.inMilliseconds}ms)',
    );

    await Future.delayed(delay);

    // 检查请求是否已被 cancel
    if (err.requestOptions.cancelToken?.isCancelled == true) {
      handler.next(err);
      return;
    }

    err.requestOptions.extra[_retryCountKey] = nextCount;

    try {
      final response = await dio.fetch(err.requestOptions);
      handler.resolve(response);
    } catch (e) {
      // 重试也失败了，传递最新的异常（而非原始异常），方便排查
      if (e is DioException) {
        handler.next(e);
      } else {
        handler.next(err);
      }
    }
  }

  bool _shouldRetry(DioException err) {
    // 请求被取消，不重试
    if (err.type == DioExceptionType.cancel) return false;

    // 超时和连接错误，重试
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }

    // 5xx 服务端错误，重试
    final statusCode = err.response?.statusCode;
    if (statusCode != null && statusCode >= 500) {
      return true;
    }

    // 4xx 等其他错误，不重试
    return false;
  }
}
