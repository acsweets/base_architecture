import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'http_config.dart';
import 'http_exception.dart';
import 'interceptors/connectivity_interceptor.dart';
import 'interceptors/log_interceptor.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/auth_interceptor.dart';
import 'result.dart';

class HttpClient {
  static HttpClient? _instance;
  late Dio _dio;
  ConnectivityInterceptor? _connectivityInterceptor;

  HttpClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: HttpConfig.baseUrl,
        connectTimeout: HttpConfig.connectTimeout,
        receiveTimeout: HttpConfig.receiveTimeout,
        sendTimeout: HttpConfig.sendTimeout,
        headers: HttpConfig.headers,
      ),
    );

    _connectivityInterceptor = ConnectivityInterceptor();

    // ⚠️ 拦截器顺序很重要，RetryInterceptor 依赖这个顺序：
    //
    // 1. ConnectivityInterceptor — 无网络时立即失败
    // 2. AuthInterceptor         — 注入 Token
    // 3. HttpLogInterceptor      — 记录请求/响应
    // 4. RetryInterceptor        — 超时和 5xx 自动重试
    //    ↳ 重试时 dio.fetch() 会重走整条链（1→2→3→4→5），
    //      这意味着重试请求会重新检测网络、注入最新 token、打印日志。
    //      通过 _retryCountKey 计数防止无限循环。
    //      重试失败后异常会经过 ErrorInterceptor 正常包装。
    // 5. ErrorInterceptor        — DioException → HttpException
    _dio.interceptors.addAll([
      _connectivityInterceptor!,
      AuthInterceptor(),
      HttpLogInterceptor(),
      RetryInterceptor(dio: _dio),
      ErrorInterceptor(),
    ]);
  }

  static HttpClient get instance {
    _instance ??= HttpClient._internal();
    return _instance!;
  }

  /// 重建单例实例。
  ///
  /// 用于 baseUrl 变更后重建 Dio（包括拦截器），
  /// 确保新配置完整生效。已发出的请求不受影响。
  static void resetInstance() {
    _instance?._connectivityInterceptor?.dispose();
    _instance?._dio.close();
    _instance = null;
  }

  /// 仅用于测试：重置单例以便注入 mock。
  @visibleForTesting
  static void resetForTesting() => resetInstance();

  /// 底层 Dio 实例，用于 upload / download 等不走 Result 封装的场景。
  Dio get dio => _dio;

  // ==================== Result 封装请求 ====================

  /// GET 请求，返回 Result<T>
  ///
  /// [fromJsonT] 用于将 data 字段反序列化为强类型 T
  Future<Result<T>> getResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 Result<T>
  Future<Result<T>> postResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// PUT 请求，返回 Result<T>
  Future<Result<T>> putResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// DELETE 请求，返回 Result<T>
  Future<Result<T>> deleteResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  // ==================== ListResult 封装请求 ====================

  /// GET 请求，返回 ListResult<T>
  Future<ListResult<T>> getListResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return ListResult.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 ListResult<T>
  Future<ListResult<T>> postListResult<T>(
    String path, {
    FromJson<T>? fromJsonT,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return ListResult.fromJson(response.data!, fromJson: fromJsonT);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }

  // ==================== 特殊请求 ====================

  /// 上传文件
  ///
  /// 不走 Result 封装，返回原始 Response。
  /// 调用方自行处理响应格式。
  Future<Response> upload(
    String path, {
    required FormData formData,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    return await _dio.post(
      path,
      data: formData,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }

  /// 下载文件
  Future<Response> download(
    String urlPath,
    String savePath, {
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    return await _dio.download(
      urlPath,
      savePath,
      onReceiveProgress: onReceiveProgress,
      cancelToken: cancelToken,
    );
  }

  // ==================== 内部方法 ====================

  /// 从异常中提取错误信息
  ///
  /// ErrorInterceptor 已将 DioException 转为 HttpException，
  /// 这里只负责从中取出 message，不做额外的映射逻辑。
  String _getErrorMsg(dynamic e) {
    if (e is DioException) {
      final error = e.error;
      if (error is HttpException) {
        return error.message;
      }
      return e.message ?? '请求失败';
    }
    return e.toString();
  }
}
