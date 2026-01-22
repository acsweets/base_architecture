import 'code_handler.dart';

/// 统一响应结果
class Result<T> {
  final int code;
  final String msg;
  final T? data;

  Result({required this.code, required this.msg, this.data});

  /// 是否成功
  bool get isSuccess => code == 0 || code == 200;

  /// 是否失败
  bool get isError => !isSuccess;

  /// 从 JSON 解析（data 保持原始类型）
  factory Result.fromJson(Map<String, dynamic> json, {bool handleCode = true}) {
    final code = json['code'] ?? -1;
    final msg = json['msg'] ?? json['message'] ?? '';

    if (handleCode) {
      CodeHandler.instance.handleCode(code, msg);
    }

    return Result(code: code, msg: msg, data: json['data'] as T?);
  }

  /// 成功结果
  factory Result.success(T? data, {String msg = 'success'}) {
    return Result(code: 0, msg: msg, data: data);
  }

  /// 失败结果
  factory Result.error(String msg, {int code = -1, bool showToast = true}) {
    if (showToast) {
      CodeHandler.instance.handleCode(code, msg);
    }
    return Result(code: code, msg: msg, data: null);
  }

  @override
  String toString() => 'Result(code: $code, msg: $msg, data: $data)';
}

/// 列表响应结果
class ListResult<T> {
  final int code;
  final String msg;
  final List<T> list;
  final int? total;
  final int? page;
  final int? pageSize;

  ListResult({
    required this.code,
    required this.msg,
    required this.list,
    this.total,
    this.page,
    this.pageSize,
  });

  /// 是否成功
  bool get isSuccess => code == 0 || code == 200;

  /// 是否失败
  bool get isError => !isSuccess;

  /// 是否为空
  bool get isEmpty => list.isEmpty;

  /// 是否有更多数据
  bool get hasMore {
    if (total == null || page == null || pageSize == null) return false;
    return page! * pageSize! < total!;
  }

  /// 从 JSON 解析
  factory ListResult.fromJson(
    Map<String, dynamic> json, {
    bool handleCode = true,
  }) {
    final code = json['code'] ?? -1;
    final msg = json['msg'] ?? json['message'] ?? '';

    if (handleCode) {
      CodeHandler.instance.handleCode(code, msg);
    }

    // 兼容多种数据结构
    final data = json['data'];
    List rawList = [];

    if (data is List) {
      // data 直接是列表
      rawList = data;
    } else if (data is Map<String, dynamic>) {
      // data 是对象，列表在 list/items/records 字段中
      rawList = data['list'] ?? data['items'] ?? data['records'] ?? [];
    }

    return ListResult(
      code: code,
      msg: msg,
      list: rawList.cast<T>(),
      total: data is Map ? (data['total'] ?? data['count']) : null,
      page: data is Map ? (data['page'] ?? data['pageNum']) : null,
      pageSize: data is Map ? (data['pageSize'] ?? data['size']) : null,
    );
  }

  /// 成功结果
  factory ListResult.success(
    List<T> list, {
    String msg = 'success',
    int? total,
  }) {
    return ListResult(code: 0, msg: msg, list: list, total: total);
  }

  /// 失败结果
  factory ListResult.error(String msg, {int code = -1, bool showToast = true}) {
    if (showToast) {
      CodeHandler.instance.handleCode(code, msg);
    }
    return ListResult(code: code, msg: msg, list: []);
  }

  @override
  String toString() =>
      'ListResult(code: $code, msg: $msg, list: ${list.length} items, total: $total)';
}
