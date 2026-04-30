import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import '../http_exception.dart';

/// 网络连通性预检拦截器
///
/// 通过监听网络状态变化缓存当前连接类型，请求前直接读缓存判断，
/// 避免每次请求都调 checkConnectivity() 带来的开销。
///
/// 注意：connectivity_plus 只检测网络接口是否可用（WiFi/移动数据是否开启），
/// 不保证有实际的 Internet 访问（比如连了没网的 WiFi）。
/// 所以这只是一个快速失败的优化，不能替代超时和错误处理。
class ConnectivityInterceptor extends Interceptor {
  ConnectivityInterceptor() {
    _init();
  }

  List<ConnectivityResult> _currentStatus = [ConnectivityResult.wifi];
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  void _init() {
    // 初始检测一次
    Connectivity()
        .checkConnectivity()
        .then((result) {
          _currentStatus = result;
        })
        .catchError((_) {
          // 检测失败时保持默认值（假设有网），不阻塞请求
        });

    // 监听后续变化
    _subscription = Connectivity().onConnectivityChanged.listen((result) {
      _currentStatus = result;
    });
  }

  /// 释放监听（HttpClient.resetInstance 时会重建拦截器，旧的会被 GC）
  void dispose() {
    _subscription?.cancel();
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // 直接读缓存，无 async 开销
    if (_currentStatus.length == 1 &&
        _currentStatus.contains(ConnectivityResult.none)) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: NetworkException(message: '当前无网络连接'),
          type: DioExceptionType.connectionError,
        ),
      );
      return;
    }

    handler.next(options);
  }
}
