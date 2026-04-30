import '../utils/log_util.dart';

/// 用户模型
class UserModel {
  final int id;
  final String username;
  final String? avatar;
  final String? email;
  final String? phone;

  UserModel({
    required this.id,
    required this.username,
    this.avatar,
    this.email,
    this.phone,
  });

  factory UserModel.fromJson(dynamic json) {
    final map = json as Map<String, dynamic>;
    try {
      return UserModel(
        id: _parse<int>(map, 'id', fallback: 0),
        username: _parse<String>(map, 'username', fallback: ''),
        avatar: map['avatar'] as String?,
        email: map['email'] as String?,
        phone: map['phone'] as String?,
      );
    } catch (e, stackTrace) {
      Log.e(
        '🔴 [UserModel.fromJson] 解析失败\n'
        '   原始数据: $map\n'
        '   错误信息: $e',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'avatar': avatar,
      'email': email,
      'phone': phone,
    };
  }

  /// 安全解析字段，类型不匹配时打印详细日志
  static T _parse<T>(
    Map<String, dynamic> map,
    String key, {
    required T fallback,
  }) {
    final value = map[key];
    if (value == null) return fallback;
    if (value is T) return value;

    Log.w(
      '⚠️ [UserModel] 字段类型不匹配\n'
      '   字段: "$key"\n'
      '   期望类型: $T\n'
      '   实际类型: ${value.runtimeType}\n'
      '   实际值: $value',
    );

    // 尝试常见的类型兼容转换
    try {
      if (T == int && value is String) return int.parse(value) as T;
      if (T == int && value is double) return value.toInt() as T;
      if (T == double && value is int) return value.toDouble() as T;
      if (T == double && value is String) return double.parse(value) as T;
      if (T == String && value is num) return value.toString() as T;
    } catch (_) {
      // 转换也失败了，用 fallback
    }

    return fallback;
  }
}

/// 登录响应模型
class LoginResult {
  final String token;
  final UserModel? user;

  LoginResult({required this.token, this.user});

  factory LoginResult.fromJson(dynamic json) {
    final map = json as Map<String, dynamic>;
    try {
      return LoginResult(
        token: map['token'] as String? ?? '',
        user: map['user'] != null ? UserModel.fromJson(map['user']) : null,
      );
    } catch (e, stackTrace) {
      Log.e(
        '🔴 [LoginResult.fromJson] 解析失败\n'
        '   原始数据: $map\n'
        '   错误信息: $e',
        e,
        stackTrace,
      );
      rethrow;
    }
  }
}
