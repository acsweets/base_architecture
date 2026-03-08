import 'package:dio/dio.dart';
import '../http_client.dart';
import '../http_config.dart';
import '../result.dart';

/// 用户相关 API
/// 服务端使用 session/cookie 认证，登录成功后服务端通过 Set-Cookie 下发 session，
/// 后续请求由 CookieManager 自动携带 cookie。
class UserApi {
  final HttpClient _client;

  UserApi(this._client);

  /// 登录（FormData 传参）
  /// 服务端登录成功返回 302 重定向或 200 + HTML，通过 Set-Cookie 建立 session。
  /// 返回完整 Response 以便调用方判断登录结果。
  Future<Response<dynamic>> login(
    String username,
    String password, {
    bool rememberMe = false,
  }) {
    final formData = FormData.fromMap({
      'username': username,
      'password': password,
      'remember_me': rememberMe,
    });
    return _client.postRaw(
      '/login',
      data: formData,
      options: Options(
        // 登录接口可能返回 HTML 而非 JSON
        responseType: ResponseType.plain,
      ),
    );
  }

  /// 获取用户信息
  Future<Result> getUserInfo() {
    return _client.getResult('/api/user/info');
  }

  /// 获取个人资料
  /// 服务端返回 HTML 页面，需要从中解析用户信息
  /// 请求路径：GET /profile?group=default（与浏览器行为一致）
  Future<Response<dynamic>> getProfile() {
    return _client.dio.get(
      '/profile',
      queryParameters: {'group': 'default'},
      options: Options(responseType: ResponseType.plain),
    );
  }

  /// 更新用户信息
  Future<Result> updateUserInfo(Map<String, dynamic> data) {
    return _client.putResult('/api/user/info', data: data);
  }

  /// 修改密码
  Future<Result> changePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    return _client.postResult(
      '/api/user/change-password',
      data: {'old_password': oldPassword, 'new_password': newPassword},
    );
  }

  /// 退出登录
  /// 服务端清除 session，客户端同步清除 cookie
  Future<Response<dynamic>> logout() {
    return _client.dio.get(
      '/logout',
      options: Options(responseType: ResponseType.plain),
    );
  }

  /// 激活会员（JSON body: {"card_code": "xxx"}）
  /// 需要携带 X-Sig-Token 头，该 token 从激活页面 HTML 中获取
  Future<Response<dynamic>> activateVip(
    String cardCode, {
    String? sigToken,
  }) async {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Origin': HttpConfig.baseUrl,
      'Referer': '${HttpConfig.baseUrl}/vip?group=default',
    };
    if (sigToken != null && sigToken.isNotEmpty) {
      headers['X-Sig-Token'] = sigToken;
    }
    return _client.dio.post(
      '/api/activate_vip',
      data: {'card_code': cardCode},
      options: Options(headers: headers),
    );
  }

  /// 获取激活会员页面 HTML（用于提取 sigToken）
  /// 从 profile HTML 中发现激活链接为 /vip?group=default
  Future<Response<dynamic>> getActivateVipPage() {
    return _client.dio.get(
      '/vip',
      queryParameters: {'group': 'default'},
      options: Options(responseType: ResponseType.plain),
    );
  }

  /// 获取 dashboard 页面 HTML（用于提取 sigToken）
  Future<Response<dynamic>> getDashboardPage() {
    return _client.dio.get(
      '/dashboard',
      options: Options(responseType: ResponseType.plain),
    );
  }

  /// 阅读故事（加密传输）
  /// 请求：{"encrypted": "AES加密后的Base64"}
  /// 响应：{"encrypted": "AES加密后的Base64"} 或直接 JSON
  /// 需要携带 Referer 和 Origin 头模拟浏览器请求，否则服务端可能返回 503
  Future<Response<dynamic>> readStory(
    String encryptedBody, {
    String? sigToken,
  }) async {
    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Origin': HttpConfig.baseUrl,
      'Referer': '${HttpConfig.baseUrl}/dashboard?group=default',
    };
    if (sigToken != null && sigToken.isNotEmpty) {
      headers['X-Sig-Token'] = sigToken;
    }
    return _client.dio.post(
      '/api/read',
      data: {'encrypted': encryptedBody},
      options: Options(headers: headers),
    );
  }
}
