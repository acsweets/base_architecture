import '../http/http.dart';
import 'storage_manager.dart';

/// 登录结果
class LoginResult {
  final bool success;
  final String message;

  const LoginResult({required this.success, this.message = ''});
}

/// 用户管理单例
/// 服务端使用 session/cookie 认证，登录状态通过本地标记 + cookie 共同判断。
/// 登录成功后在本地存储标记，退出时清除标记和 cookie。
class UserManager {
  static UserManager? _instance;
  UserManager._internal();

  static UserManager get instance {
    _instance ??= UserManager._internal();
    return _instance!;
  }

  /// 是否已登录（本地标记，配合 cookie 使用）
  bool get isLoggedIn {
    return StorageManager.instance.getBool(StorageKeys.isLoggedIn) ?? false;
  }

  /// 初始化 - 恢复登录状态
  Future<void> init() async {
    // cookie 由 PersistCookieJar 自动持久化，无需额外恢复
  }

  /// 登录
  /// 服务端通过 Set-Cookie 建立 session，成功标志：
  /// - HTTP 302 重定向（Location 指向 dashboard 或 /）
  /// - HTTP 200 但响应内容包含 dashboard/首页相关元素
  /// 失败标志：响应 HTML 中仍包含登录表单或错误提示
  Future<LoginResult> login(
    String username,
    String password, {
    bool rememberMe = false,
  }) async {
    try {
      final response = await Http.userApi.login(
        username,
        password,
        rememberMe: rememberMe,
      );

      final statusCode = response.statusCode ?? 0;
      final body = response.data?.toString() ?? '';

      // 判断登录成功：
      // 1. 302 重定向（最常见的成功标志）
      if (statusCode >= 300 && statusCode < 400) {
        await _markLoggedIn();
        return const LoginResult(success: true);
      }

      // 2. 200 但页面内容包含 dashboard/首页元素（已登录状态）
      if (statusCode == 200) {
        final isDashboard =
            body.contains('dashboard') ||
            body.contains('首页') ||
            body.contains('nav-link');
        final isStillLoginPage =
            body.contains('用户登录') &&
            body.contains('username') &&
            body.contains('password');

        if (isDashboard && !isStillLoginPage) {
          await _markLoggedIn();
          return const LoginResult(success: true);
        }

        // 仍在登录页，提取错误信息
        final errorMsg = _extractFlashMessage(body);
        return LoginResult(
          success: false,
          message: errorMsg.isNotEmpty ? errorMsg : 'Login failed',
        );
      }

      return LoginResult(
        success: false,
        message: 'Unexpected status: $statusCode',
      );
    } catch (e) {
      return LoginResult(success: false, message: e.toString());
    }
  }

  /// 退出登录
  /// 先调用服务端退出接口清除 session，再清除本地 cookie 和登录标记
  Future<void> logout() async {
    try {
      await Http.userApi.logout();
    } catch (_) {
      // 即使接口失败也继续清除本地数据
    }
    await Http.client.clearCookies();
    await StorageManager.instance.remove(StorageKeys.isLoggedIn);
  }

  /// 标记为已登录
  Future<void> _markLoggedIn() async {
    await StorageManager.instance.setBool(StorageKeys.isLoggedIn, true);
  }

  /// 从 HTML 中提取 flash 错误消息
  /// 服务端在登录失败时通过 flash message 展示错误
  String _extractFlashMessage(String html) {
    // 匹配 flash-message 中的文本内容
    final flashRegex = RegExp(r'flash-message[^>]*>([^<]+)<');
    final match = flashRegex.firstMatch(html);
    if (match != null) {
      return match.group(1)?.trim() ?? '';
    }
    // 匹配 alert 类中的文本
    final alertRegex = RegExp(r'class="alert[^"]*"[^>]*>([^<]+)<');
    final alertMatch = alertRegex.firstMatch(html);
    if (alertMatch != null) {
      return alertMatch.group(1)?.trim() ?? '';
    }
    return '';
  }
}
