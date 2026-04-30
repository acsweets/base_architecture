import 'dart:async';

import 'package:flutter/foundation.dart';
import '../utils/log_util.dart';

/// 异常上报回调
///
/// [error] 异常对象
/// [stackTrace] 调用栈
/// [context] 额外上下文信息（如 "Flutter Framework" / "Dart Zone"）
typedef ErrorReportCallback =
    Future<void> Function(Object error, StackTrace? stackTrace, String context);

/// 全局异常处理器
///
/// 捕获三类异常：
/// 1. Flutter Framework 异常（Widget build / layout / paint 等）
/// 2. Dart Zone 未捕获异常（Future 未处理的错误等）
/// 3. Platform Dispatcher 异常（平台通道错误等）
///
/// 使用方式：
/// ```dart
/// // 1. 在 main 中初始化
/// GlobalErrorHandler.init();
///
/// // 2. 注册上报回调（可选，如 Sentry / Crashlytics）
/// GlobalErrorHandler.onError = (error, stack, context) async {
///   await Sentry.captureException(error, stackTrace: stack);
/// };
///
/// // 3. 用 runGuarded 包裹 runApp
/// GlobalErrorHandler.runGuarded(() => runApp(const MyApp()));
/// ```
class GlobalErrorHandler {
  GlobalErrorHandler._();

  /// 自定义异常上报回调
  ///
  /// 设置后，所有捕获的异常都会调用此回调。
  /// 适合接入 Sentry、Crashlytics、自建上报服务等。
  static ErrorReportCallback? onError;

  /// 初始化全局异常捕获
  ///
  /// 必须在 `WidgetsFlutterBinding.ensureInitialized()` 之后调用。
  static void init() {
    // 1. Flutter Framework 异常
    FlutterError.onError = _handleFlutterError;

    // 2. Platform Dispatcher 异常（Flutter 3.3+）
    PlatformDispatcher.instance.onError = (error, stack) {
      _reportError(error, stack, 'Platform Dispatcher');
      return true; // 返回 true 表示已处理，不再向上传播
    };
  }

  /// 在受保护的 Zone 中运行应用
  ///
  /// 捕获所有 Dart Zone 内未处理的异步异常。
  static void runGuarded(VoidCallback body) {
    runZonedGuarded(body, (error, stackTrace) {
      _reportError(error, stackTrace, 'Dart Zone');
    });
  }

  /// 处理 Flutter Framework 异常
  static void _handleFlutterError(FlutterErrorDetails details) {
    // Debug 模式下保留默认行为（红屏 + 控制台输出）
    if (kDebugMode) {
      FlutterError.dumpErrorToConsole(details);
    }

    _reportError(
      details.exception,
      details.stack,
      'Flutter Framework: ${details.library ?? "unknown"}',
    );
  }

  /// 统一异常上报入口
  static void _reportError(
    Object error,
    StackTrace? stackTrace,
    String context,
  ) {
    // 始终记录日志
    Log.f('💥 [$context] Uncaught exception', error, stackTrace);

    // 调用自定义上报回调
    if (onError != null) {
      try {
        onError!(error, stackTrace, context);
      } catch (e) {
        // 上报回调本身出错时，只记录日志，不再向上抛
        Log.e('Error reporter failed', e);
      }
    }
  }
}
