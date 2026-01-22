import 'package:dio/dio.dart';
import 'http_config.dart';
import 'interceptors/log_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/auth_interceptor.dart';
import 'result.dart';

class HttpClient {
  static HttpClient? _instance;
  late Dio _dio;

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

    // 添加拦截器（顺序：认证 -> 日志 -> 错误处理）
    _dio.interceptors.addAll([
      AuthInterceptor(),
      HttpLogInterceptor(),
      ErrorInterceptor(),
    ]);
  }

  static HttpClient get instance {
    _instance ??= HttpClient._internal();
    return _instance!;
  }

  Dio get dio => _dio;

  /// GET 请求
  Future<T?> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  /// POST 请求
  Future<T?> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  /// PUT 请求
  Future<T?> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  /// DELETE 请求
  Future<T?> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
    return response.data;
  }

  /// 上传文件
  Future<T?> upload<T>(
    String path, {
    required FormData formData,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post<T>(
      path,
      data: formData,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    return response.data;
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

  // ==================== Result 封装请求 ====================

  /// GET 请求，返回 Result<T>
  Future<Result<T>> getResult<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 Result<T>
  Future<Result<T>> postResult<T>(
    String path, {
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
      return Result.fromJson(response.data!);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// PUT 请求，返回 Result<T>
  Future<Result<T>> putResult<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// DELETE 请求，返回 Result<T>
  Future<Result<T>> deleteResult<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return Result.fromJson(response.data!);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  String _getErrorMsg(dynamic e) {
    if (e is DioException) {
      return e.error?.toString() ?? e.message ?? '请求失败';
    }
    return e.toString();
  }

  // ==================== ListResult 封装请求 ====================

  /// GET 请求，返回 ListResult<T>
  Future<ListResult<T>> getListResult<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      return ListResult.fromJson(response.data!);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 ListResult<T>
  Future<ListResult<T>> postListResult<T>(
    String path, {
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
      return ListResult.fromJson(response.data!);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }
}
