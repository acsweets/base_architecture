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
  Future<Result> login(String username, String password) async {
    final result = await Http.userApi.login(username, password);

    if (result.isSuccess && result.data != null) {
      final data = result.data as Map<String, dynamic>;
      final token = data['token'];
      if (token != null) {
        // 保存 token（拦截器会自动读取）
        await StorageManager.instance.setString(StorageKeys.token, token);
        await fetchUserInfo();
      }
    }

    return result;
  }

  /// 获取用户信息
  Future<Result> fetchUserInfo() async {
    final result = await Http.userApi.getUserInfo();

    if (result.isSuccess && result.data != null) {
      final data = result.data as Map<String, dynamic>;
      _currentUser = UserModel.fromJson(data);
      await StorageManager.instance.setString(
        StorageKeys.user,
        json.encode(_currentUser!.toJson()),
      );
    }

    return result;
  }

  /// 退出登录
  Future<void> logout() async {
    _currentUser = null;
    await StorageManager.instance.remove(StorageKeys.token);
    await StorageManager.instance.remove(StorageKeys.user);
  }
}
