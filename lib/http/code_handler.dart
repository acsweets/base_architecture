import '../utils/toast_util.dart';

/// 业务状态码定义
class ApiCode {
  static const int success = 0;
  static const int success200 = 200;

  // 认证相关
  static const int tokenExpired = 401;
  static const int tokenInvalid = 402;
  static const int noPermission = 403;

  // 业务错误
  static const int paramError = 400;
  static const int notFound = 404;
  static const int serverError = 500;

  // 自定义业务码（根据实际后端定义调整）
  static const int userNotExist = 1001;
  static const int passwordError = 1002;
  static const int accountDisabled = 1003;
  static const int frequentRequest = 1004;
}

/// 状态码处理器
class CodeHandler {
  static CodeHandler? _instance;
  CodeHandler._internal();

  static CodeHandler get instance {
    _instance ??= CodeHandler._internal();
    return _instance!;
  }

  /// Token 过期回调
  Function? onTokenExpired;

  /// 处理状态码，返回是否需要继续处理
  bool handleCode(int code, String? msg, {bool showToast = true}) {
    final message = msg ?? _getDefaultMessage(code);

    switch (code) {
      case ApiCode.success:
      case ApiCode.success200:
        return true;

      case ApiCode.tokenExpired:
      case ApiCode.tokenInvalid:
        if (showToast) ToastUtil.error(message);
        onTokenExpired?.call();
        return false;

      case ApiCode.noPermission:
        if (showToast) ToastUtil.error(message);
        return false;

      case ApiCode.paramError:
      case ApiCode.notFound:
      case ApiCode.serverError:
      case ApiCode.userNotExist:
      case ApiCode.passwordError:
      case ApiCode.accountDisabled:
      case ApiCode.frequentRequest:
        if (showToast) ToastUtil.error(message);
        return false;

      default:
        if (code != ApiCode.success && code != ApiCode.success200) {
          if (showToast && message.isNotEmpty) {
            ToastUtil.error(message);
          }
        }
        return code == ApiCode.success || code == ApiCode.success200;
    }
  }

  /// 获取默认提示信息
  String _getDefaultMessage(int code) {
    switch (code) {
      case ApiCode.success:
      case ApiCode.success200:
        return '操作成功';
      case ApiCode.tokenExpired:
        return '登录已过期，请重新登录';
      case ApiCode.tokenInvalid:
        return '登录信息无效，请重新登录';
      case ApiCode.noPermission:
        return '暂无权限访问';
      case ApiCode.paramError:
        return '请求参数错误';
      case ApiCode.notFound:
        return '请求资源不存在';
      case ApiCode.serverError:
        return '服务器异常，请稍后重试';
      case ApiCode.userNotExist:
        return '用户不存在';
      case ApiCode.passwordError:
        return '密码错误';
      case ApiCode.accountDisabled:
        return '账号已被禁用';
      case ApiCode.frequentRequest:
        return '请求过于频繁，请稍后重试';
      default:
        return '请求失败';
    }
  }
}
