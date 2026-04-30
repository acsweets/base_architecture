import 'package:dio/dio.dart';
import '../http_client.dart';
import '../result.dart';
import '../../models/user_model.dart';

/// 用户相关 API
class UserApi {
  final HttpClient _client;

  UserApi(this._client);

  /// 登录
  Future<Result<LoginResult>> login(
    String username,
    String password, {
    CancelToken? cancelToken,
  }) {
    return _client.postResult(
      '/api/login',
      fromJsonT: LoginResult.fromJson,
      data: {'username': username, 'password': password},
      cancelToken: cancelToken,
    );
  }

  /// 获取用户信息
  Future<Result<UserModel>> getUserInfo({CancelToken? cancelToken}) {
    return _client.getResult(
      '/api/user/info',
      fromJsonT: UserModel.fromJson,
      cancelToken: cancelToken,
    );
  }

  /// 更新用户信息
  Future<Result<UserModel>> updateUserInfo(
    Map<String, dynamic> data, {
    CancelToken? cancelToken,
  }) {
    return _client.putResult(
      '/api/user/info',
      fromJsonT: UserModel.fromJson,
      data: data,
      cancelToken: cancelToken,
    );
  }

  /// 修改密码
  Future<Result<void>> changePassword({
    required String oldPassword,
    required String newPassword,
    CancelToken? cancelToken,
  }) {
    return _client.postResult(
      '/api/user/change-password',
      data: {'old_password': oldPassword, 'new_password': newPassword},
      cancelToken: cancelToken,
    );
  }

  /// 退出登录
  Future<Result<void>> logout({CancelToken? cancelToken}) {
    return _client.postResult('/api/logout', cancelToken: cancelToken);
  }
}
