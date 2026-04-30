import 'package:flutter/material.dart';
import 'page_state.dart';

/// 状态管理公共基类
///
/// 封装 state / errorMsg / setLoading / setError 等通用逻辑，
/// [BaseController] 和 [BaseListController] 继承它，避免重复代码。
abstract class _BaseStateController extends ChangeNotifier {
  PageState _state = PageState.initial;
  String _errorMsg = '';

  PageState get state => _state;
  String get errorMsg => _errorMsg;

  bool get isLoading => _state == PageState.loading;
  bool get isSuccess => _state == PageState.success;
  bool get isError => _state == PageState.error;
  bool get isEmpty => _state == PageState.empty;

  /// 设置加载中状态
  void setLoading() {
    _state = PageState.loading;
    notifyListeners();
  }

  /// 设置空数据状态
  void setEmpty() {
    _state = PageState.empty;
    notifyListeners();
  }

  /// 设置错误状态
  void setError(String msg) {
    _errorMsg = msg;
    _state = PageState.error;
    notifyListeners();
  }

  /// 加载数据（子类实现）
  Future<void> loadData();

  /// 刷新数据
  Future<void> refresh() => loadData();
}

/// 基础控制器（单对象数据）
///
/// 纯状态管理，不依赖任何网络库。
/// 需要发网络请求的子类请混入 [RequestCancelMixin]。
abstract class BaseController<T> extends _BaseStateController {
  T? _data;

  T? get data => _data;

  /// 设置成功状态
  void setSuccess(T? data) {
    _data = data;
    _state = PageState.success;
    notifyListeners();
  }

  /// 重置状态
  void reset() {
    _state = PageState.initial;
    _errorMsg = '';
    _data = null;
    notifyListeners();
  }
}

/// 列表控制器（分页列表数据）
///
/// 纯状态管理，不依赖任何网络库。
/// 需要发网络请求的子类请混入 [RequestCancelMixin]。
///
/// [pageSize] 可通过构造函数自定义，默认 20。
abstract class BaseListController<T> extends _BaseStateController {
  BaseListController({int pageSize = 20}) : _pageSize = pageSize;

  List<T> _list = [];
  int _page = 1;
  final int _pageSize;
  int? _total;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  List<T> get list => _list;
  int get page => _page;
  int get pageSize => _pageSize;
  int? get total => _total;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  /// 设置成功状态
  void setSuccess(List<T> data, {int? total, bool hasMore = true}) {
    _list = data;
    _total = total;
    _hasMore = hasMore;
    _state = data.isEmpty ? PageState.empty : PageState.success;
    notifyListeners();
  }

  /// 追加数据（加载更多）
  void appendData(List<T> data, {int? total, bool hasMore = true}) {
    _list.addAll(data);
    _total = total;
    _hasMore = hasMore;
    _isLoadingMore = false;
    notifyListeners();
  }

  /// 设置错误状态
  @override
  void setError(String msg) {
    _errorMsg = msg;
    _state = PageState.error;
    _isLoadingMore = false;
    notifyListeners();
  }

  /// 重置状态
  void reset() {
    _state = PageState.initial;
    _errorMsg = '';
    _list = [];
    _page = 1;
    _total = null;
    _hasMore = true;
    _isLoadingMore = false;
    notifyListeners();
  }

  /// 刷新数据
  @override
  Future<void> refresh() {
    _page = 1;
    _hasMore = true;
    return loadData();
  }

  /// 加载更多
  ///
  /// 先递增页码再调 [loadData]。如果加载失败（loadData 抛异常
  /// 或子类调了 setError），页码自动回退，确保下次重试不丢页。
  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore) return;
    _isLoadingMore = true;
    _page++;
    notifyListeners();

    bool failed = false;
    try {
      await loadData();
      // loadData 正常返回后，检查子类是否调了 setError
      failed = _state == PageState.error;
    } catch (_) {
      // loadData 抛异常但没调 setError，也算失败
      failed = true;
      _isLoadingMore = false;
    }

    if (failed) {
      _page--;
    }
  }
}
