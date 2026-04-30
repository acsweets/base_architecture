/// HTTP 模块统一导出
library;

export 'http_client.dart';
export 'http_config.dart';
export 'http_exception.dart';
export 'result.dart';
export 'code_handler.dart';

import 'http_client.dart';
import 'api/user_api.dart';

/// HTTP 统一入口
///
/// Api 实例懒加载，HttpClient.resetInstance() 后自动重建。
/// 如果未来 Api 类有缓存或状态，不会因为每次 new 而丢失。
class Http {
  Http._();

  static UserApi? _userApi;

  /// 用户相关 API
  static UserApi get userApi {
    if (_userApi == null || _needsRebuild()) {
      _userApi = UserApi(HttpClient.instance);
      _lastClient = HttpClient.instance;
    }
    return _userApi!;
  }

  /// 原始 client（用于自定义请求）
  static HttpClient get client => HttpClient.instance;

  // 跟踪 HttpClient 实例是否变了（resetInstance 后会变）
  static HttpClient? _lastClient;

  static bool _needsRebuild() => _lastClient != HttpClient.instance;
}
