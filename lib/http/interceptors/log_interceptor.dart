import 'package:dio/dio.dart';
import '../http_config.dart';
import '../../utils/log_util.dart';

/// 日志拦截器
class HttpLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (HttpConfig.enableLog) {
      Log.network('REQUEST: ${options.method} ${options.uri}');
      Log.d({
        'Headers': options.headers,
        'Body': options.data,
        'Query': options.queryParameters,
      });
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (HttpConfig.enableLog) {
      Log.network(
        'RESPONSE: ${response.statusCode} ${response.requestOptions.uri}',
      );
      Log.d({'Data': response.data});
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (HttpConfig.enableLog) {
      Log.e('ERROR: ${err.type} ${err.requestOptions.uri}', err);
    }
    handler.next(err);
  }
}
