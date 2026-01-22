/// HTTP 模块统一导出
library;

export 'http_client.dart';
export 'http_config.dart';
export 'http_exception.dart';
export 'api_response.dart';
export 'result.dart';
export 'code_handler.dart';

import 'http_client.dart';
import 'api/user_api.dart';

/// HTTP 统一入口
class Http {
  Http._();

  static final HttpClient _client = HttpClient.instance;

  /// 用户相关 API
  static final UserApi userApi = UserApi(_client);

  /// 原始 client（用于自定义请求）
  static HttpClient get client => _client;
}
