import 'dart:async';
import 'package:event_bus/event_bus.dart';

/// 全局事件总线
final eventBus = EventBus();

/// 事件总线工具类
class EventBusUtil {
  EventBusUtil._();

  static final EventBus _eventBus = eventBus;

  /// 发送事件
  static void fire<T>(T event) {
    _eventBus.fire(event);
  }

  /// 监听事件
  static StreamSubscription<T> on<T>(void Function(T event) callback) {
    return _eventBus.on<T>().listen(callback);
  }

  /// 销毁事件总线
  static void destroy() {
    _eventBus.destroy();
  }
}

// ==================== 事件定义 ====================

/// 事件基类
abstract class BaseEvent {}

/// 用户登录事件
class UserLoginEvent extends BaseEvent {
  final String userId;
  UserLoginEvent(this.userId);
}

/// 用户退出事件
class UserLogoutEvent extends BaseEvent {}

/// 用户信息更新事件
class UserInfoUpdateEvent extends BaseEvent {}

/// 主题切换事件
class ThemeChangeEvent extends BaseEvent {
  final int themeIndex;
  ThemeChangeEvent(this.themeIndex);
}

/// 语言切换事件
class LanguageChangeEvent extends BaseEvent {
  final String languageCode;
  LanguageChangeEvent(this.languageCode);
}
