import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:path_provider/path_provider.dart';
import 'http_config.dart';
import 'interceptors/log_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/auth_interceptor.dart';
import 'result.dart';

/// HTTP 客户端单例
/// 使用 PersistCookieJar 实现 session/cookie-based 认证，
/// 服务端通过 Set-Cookie 管理会话，客户端自动携带 cookie。
class HttpClient {
  static HttpClient? _instance;
  late Dio _dio;
  PersistCookieJar? _cookieJar;

  HttpClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: HttpConfig.baseUrl,
        connectTimeout: HttpConfig.connectTimeout,
        receiveTimeout: HttpConfig.receiveTimeout,
        sendTimeout: HttpConfig.sendTimeout,
        headers: HttpConfig.headers,
        // 允许手动处理重定向（服务端登录成功返回 302）
        followRedirects: false,
        // 接受 2xx 和 3xx 状态码
        validateStatus: (status) =>
            status != null && status >= 200 && status < 400,
      ),
    );

    // 拦截器顺序：Cookie -> 认证 -> 日志 -> 错误处理
    // CookieManager 在 initCookieJar 中添加到最前面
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

  /// 初始化持久化 Cookie 存储（必须在 main 中调用）
  Future<void> initCookieJar() async {
    final dir = await getApplicationDocumentsDirectory();
    final jar = PersistCookieJar(storage: FileStorage('${dir.path}/.cookies/'));
    _cookieJar = jar;
    // CookieManager 必须在最前面，确保请求自动携带 cookie
    _dio.interceptors.insert(0, CookieManager(jar));
  }

  /// 获取 CookieJar（用于检查登录状态等）
  PersistCookieJar? get cookieJar => _cookieJar;

  /// 清除所有 cookie
  Future<void> clearCookies() async {
    final jar = _cookieJar;
    if (jar != null) {
      await jar.deleteAll();
    }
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

  /// POST 请求，返回完整 Response（用于需要检查 headers/status 的场景）
  Future<Response<T>> postRaw<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return await _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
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

  /// GET 请求，返回 `Result<T>`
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
      final data = response.data;
      if (data == null) {
        return Result.error('Empty response');
      }
      return Result.fromJson(data);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 `Result<T>`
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
      final respData = response.data;
      if (respData == null) {
        return Result.error('Empty response');
      }
      return Result.fromJson(respData);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// PUT 请求，返回 `Result<T>`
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
      final respData = response.data;
      if (respData == null) {
        return Result.error('Empty response');
      }
      return Result.fromJson(respData);
    } catch (e) {
      return Result.error(_getErrorMsg(e));
    }
  }

  /// DELETE 请求，返回 `Result<T>`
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
      final respData = response.data;
      if (respData == null) {
        return Result.error('Empty response');
      }
      return Result.fromJson(respData);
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

  /// GET 请求，返回 `ListResult<T>`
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
      final data = response.data;
      if (data == null) {
        return ListResult.error('Empty response');
      }
      return ListResult.fromJson(data);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }

  /// POST 请求，返回 `ListResult<T>`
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
      final respData = response.data;
      if (respData == null) {
        return ListResult.error('Empty response');
      }
      return ListResult.fromJson(respData);
    } catch (e) {
      return ListResult.error(_getErrorMsg(e));
    }
  }
}
