import '../http_client.dart';
import '../result.dart';

/// 用户相关 API
class UserApi {
  final HttpClient _client;

  UserApi(this._client);

  /// 登录
  Future<Result> login(String username, String password) {
    return _client.postResult(
      '/api/login',
      data: {'username': username, 'password': password},
    );
  }

  /// 获取用户信息
  Future<Result> getUserInfo() {
    return _client.getResult('/api/user/info');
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
  Future<Result> logout() {
    return _client.postResult('/api/logout');
  }
}
