import '../utils/log_util.dart';
import 'code_handler.dart';
import 'http_config.dart';

/// JSON 反序列化函数类型
typedef FromJson<T> = T Function(dynamic json);

/// 统一响应结果
class Result<T> {
  final int code;
  final String msg;
  final T? data;

  Result({required this.code, required this.msg, this.data});

  /// 是否成功
  bool get isSuccess => HttpConfig.isSuccessCode(code);

  /// 是否失败
  bool get isError => !isSuccess;

  /// 从 JSON 解析
  ///
  /// [fromJson] 用于将 data 字段反序列化为强类型 T。
  /// 如果不传 fromJson，data 保持原始类型（Map / List / 基本类型）。
  /// 解析失败时会在控制台打印详细的字段和类名信息，方便定位问题。
  factory Result.fromJson(Map<String, dynamic> json, {FromJson<T>? fromJson}) {
    final code = json['code'] ?? -1;
    final msg = json['msg'] ?? json['message'] ?? '';

    // 处理全局业务码（如 token 过期跳登录页），不弹 Toast
    CodeHandler.instance.handleCode(code, msg);

    T? data;
    if (json['data'] != null && fromJson != null) {
      try {
        data = fromJson(json['data']);
      } catch (e, stackTrace) {
        Log.e(
          '🔴 [Result] JSON 解析失败\n'
          '   目标类型: $T\n'
          '   原始数据: ${json['data']}\n'
          '   错误信息: $e',
          e,
          stackTrace,
        );
        // 解析失败时 data 保持 null，不中断流程
      }
    } else {
      try {
        data = json['data'] as T?;
      } catch (e) {
        Log.e(
          '🔴 [Result] data 类型转换失败\n'
          '   期望类型: $T\n'
          '   实际类型: ${json['data'].runtimeType}\n'
          '   实际值: ${json['data']}',
        );
      }
    }

    return Result(code: code, msg: msg, data: data);
  }

  /// 成功结果
  factory Result.success(T? data, {String msg = 'success'}) {
    return Result(code: 0, msg: msg, data: data);
  }

  /// 失败结果
  factory Result.error(String msg, {int code = -1}) {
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
  bool get isSuccess => HttpConfig.isSuccessCode(code);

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
  ///
  /// [fromJson] 用于将列表中每个元素反序列化为强类型 T。
  /// 如果不传 fromJson，元素保持原始类型。
  /// 解析失败时会在控制台打印详细的字段和类名信息，方便定位问题。
  factory ListResult.fromJson(
    Map<String, dynamic> json, {
    FromJson<T>? fromJson,
  }) {
    final code = json['code'] ?? -1;
    final msg = json['msg'] ?? json['message'] ?? '';

    // 处理全局业务码（如 token 过期跳登录页），不弹 Toast
    CodeHandler.instance.handleCode(code, msg);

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

    final List<T> typedList = [];
    if (fromJson != null) {
      for (int i = 0; i < rawList.length; i++) {
        try {
          typedList.add(fromJson(rawList[i]));
        } catch (e, stackTrace) {
          Log.e(
            '🔴 [ListResult] 列表第 $i 项解析失败\n'
            '   目标类型: $T\n'
            '   原始数据: ${rawList[i]}\n'
            '   错误信息: $e',
            e,
            stackTrace,
          );
        }
      }
    } else {
      try {
        typedList.addAll(rawList.cast<T>());
      } catch (e) {
        Log.e(
          '🔴 [ListResult] 列表 cast 失败\n'
          '   期望类型: List<$T>\n'
          '   实际数据: $rawList',
        );
      }
    }

    return ListResult(
      code: code,
      msg: msg,
      list: typedList,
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
  factory ListResult.error(String msg, {int code = -1}) {
    return ListResult(code: code, msg: msg, list: []);
  }

  @override
  String toString() =>
      'ListResult(code: $code, msg: $msg, list: ${list.length} items, total: $total)';
}
