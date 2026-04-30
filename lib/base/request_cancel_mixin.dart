import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// 请求取消混入
///
/// 为需要发起网络请求的 Controller 提供 [cancelToken]，
/// dispose 时自动取消未完成的请求，避免回调操作已销毁的 Controller。
///
/// 用法：
/// ```dart
/// class HomeController extends BaseController<UserModel>
///     with RequestCancelMixin {
///   @override
///   Future<void> loadData() async {
///     final result = await Http.userApi.getUserInfo(cancelToken: cancelToken);
///     ...
///   }
/// }
/// ```
///
/// 纯本地状态的 Controller 不需要混入，保持干净。
mixin RequestCancelMixin on ChangeNotifier {
  final CancelToken cancelToken = CancelToken();

  /// 取消所有未完成的请求
  void cancelRequests() {
    if (!cancelToken.isCancelled) {
      cancelToken.cancel('Controller disposed');
    }
  }

  @override
  void dispose() {
    cancelRequests();
    super.dispose();
  }
}
