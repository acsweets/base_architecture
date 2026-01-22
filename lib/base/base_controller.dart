import 'package:flutter/material.dart';
import 'page_state.dart';

/// 基础控制器
abstract class BaseController<T> extends ChangeNotifier {
  PageState _state = PageState.initial;
  String _errorMsg = '';
  T? _data;

  PageState get state => _state;
  String get errorMsg => _errorMsg;
  T? get data => _data;

  /// 是否正在加载
  bool get isLoading => _state == PageState.loading;

  /// 是否加载成功
  bool get isSuccess => _state == PageState.success;

  /// 是否加载失败
  bool get isError => _state == PageState.error;

  /// 是否为空
  bool get isEmpty => _state == PageState.empty;

  /// 设置加载中状态
  void setLoading() {
    _state = PageState.loading;
    notifyListeners();
  }

  /// 设置成功状态
  void setSuccess(T? data) {
    _data = data;
    _state = PageState.success;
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

  /// 重置状态
  void reset() {
    _state = PageState.initial;
    _errorMsg = '';
    _data = null;
    notifyListeners();
  }

  /// 加载数据（子类实现）
  Future<void> loadData();

  /// 刷新数据
  Future<void> refresh() => loadData();
}

/// 列表控制器
abstract class BaseListController<T> extends ChangeNotifier {
  PageState _state = PageState.initial;
  String _errorMsg = '';
  List<T> _list = [];
  int _page = 1;
  int _pageSize = 20;
  int? _total;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  PageState get state => _state;
  String get errorMsg => _errorMsg;
  List<T> get list => _list;
  int get page => _page;
  int get pageSize => _pageSize;
  int? get total => _total;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  bool get isLoading => _state == PageState.loading;
  bool get isSuccess => _state == PageState.success;
  bool get isError => _state == PageState.error;
  bool get isEmpty => _state == PageState.empty;

  /// 设置加载中状态
  void setLoading() {
    _state = PageState.loading;
    notifyListeners();
  }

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

  /// 加载数据（子类实现）
  Future<void> loadData();

  /// 刷新数据
  Future<void> refresh() {
    _page = 1;
    _hasMore = true;
    return loadData();
  }

  /// 加载更多
  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore) return;
    _isLoadingMore = true;
    _page++;
    notifyListeners();
    await loadData();
  }
}
