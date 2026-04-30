import 'package:dio/dio.dart';
import '../models/user_model.dart';
import '../http/http.dart';
import 'storage_manager.dart';
import 'dart:convert';

/// 用户管理单例
class UserManager {
  static UserManager? _instance;
  UserManager._internal();

  static UserManager get instance {
    _instance ??= UserManager._internal();
    return _instance!;
  }

  /// 当前用户信息
  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  /// 是否已登录
  bool get isLoggedIn {
    final token = StorageManager.instance.getString(StorageKeys.token);
    return token != null && token.isNotEmpty;
  }

  /// 初始化 - 从本地存储恢复用户信息
  Future<void> init() async {
    final userJson = StorageManager.instance.getString(StorageKeys.user);
    if (userJson != null) {
      _currentUser = UserModel.fromJson(json.decode(userJson));
    }
  }

  /// 登录
  Future<Result<LoginResult>> login(
    String username,
    String password, {
    CancelToken? cancelToken,
  }) async {
    final result = await Http.userApi.login(
      username,
      password,
      cancelToken: cancelToken,
    );

    if (result.isSuccess && result.data != null) {
      final loginData = result.data!;

      // 保存 token（拦截器会自动读取）
      await StorageManager.instance.setString(
        StorageKeys.token,
        loginData.token,
      );

      // 如果登录接口直接返回了用户信息，直接使用
      if (loginData.user != null) {
        _currentUser = loginData.user;
        await _saveUserToLocal();
      } else {
        // 否则单独拉取用户信息
        await fetchUserInfo(cancelToken: cancelToken);
      }
    }

    return result;
  }

  /// 获取用户信息
  Future<Result<UserModel>> fetchUserInfo({CancelToken? cancelToken}) async {
    final result = await Http.userApi.getUserInfo(cancelToken: cancelToken);

    if (result.isSuccess && result.data != null) {
      _currentUser = result.data;
      await _saveUserToLocal();
    }

    return result;
  }

  /// 退出登录
  Future<void> logout() async {
    _currentUser = null;
    await StorageManager.instance.remove(StorageKeys.token);
    await StorageManager.instance.remove(StorageKeys.user);
  }

  /// 保存用户信息到本地
  Future<void> _saveUserToLocal() async {
    if (_currentUser != null) {
      await StorageManager.instance.setString(
        StorageKeys.user,
        json.encode(_currentUser!.toJson()),
      );
    }
  }
}
