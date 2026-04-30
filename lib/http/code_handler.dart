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
///
/// 只处理需要全局响应的业务码（如 token 过期跳转），不做任何 UI 操作（Toast）。
/// Toast 提示由调用方（Controller / Page）根据 Result.isError 自行决定。
class CodeHandler {
  static CodeHandler? _instance;
  CodeHandler._internal();

  static CodeHandler get instance {
    _instance ??= CodeHandler._internal();
    return _instance!;
  }

  /// Token 过期回调
  Function? onTokenExpired;

  /// 处理状态码，返回是否为成功码
  ///
  /// 仅处理需要全局拦截的逻辑（如 token 过期跳登录页），
  /// 不弹 Toast，不做任何 UI 操作。
  bool handleCode(int code, String? msg) {
    switch (code) {
      case ApiCode.success:
      case ApiCode.success200:
        return true;

      case ApiCode.tokenExpired:
      case ApiCode.tokenInvalid:
        onTokenExpired?.call();
        return false;

      default:
        return false;
    }
  }

  /// 获取默认提示信息（供调用方使用）
  static String getDefaultMessage(int code) {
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
