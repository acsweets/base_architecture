# HTTP 网络层改进计划

> 基于 `lib/http/` 目录下现有代码的审查，按优先级列出改进项。
> 每项包含问题描述、改进方案、示例代码和涉及文件。
>
> 🔴 高优先级 ｜ 🟡 中优先级 ｜ 🟢 低优先级

---

## 当前架构概览

```
lib/http/
├── api/
│   └── user_api.dart          # 用户接口定义（手写）
├── interceptors/
│   ├── auth_interceptor.dart   # Token 注入
│   ├── error_interceptor.dart  # 异常类型转换
│   └── log_interceptor.dart    # 请求日志
├── code_handler.dart           # 业务状态码处理（不弹 Toast）
├── http_client.dart            # Dio 封装 + Result 请求
├── http_config.dart            # 超时、baseUrl 等配置
├── http_exception.dart         # 自定义异常体系
├── http.dart                   # 统一入口（Http.userApi）
└── result.dart                 # Result<T> / ListResult<T>

sync_api/                       # ApiFox 接口同步工具
├── main.dart                   # 入口脚本
└── src/
    ├── generator.dart          # 代码生成（API + Freezed 模型）
    ├── schema.dart             # Schema 解析
    └── ...                     # 其他辅助模块
```

**生成代码输出目录**：`lib/rpc/<service_name>/`

**HttpClient 参数命名已与 sync_api 对齐**：
- `xxxResult` 方法的反序列化参数统一为 `fromJsonT`
- 生成的 API 函数直接调用 `HttpClient.instance.postResult('/path', fromJsonT: Foo.fromJson, data: request.toJson())`

**优点**：
- 分层清晰：HttpClient → Api → Service 三层职责明确
- Result/ListResult 泛型封装 + FromJson 回调，类型安全
- 拦截器链（Auth → Log → Error）各司其职
- CodeHandler 集中管理业务状态码
- Http 类作为统一入口，调用方式简洁

---

## 🔴 高优先级

### 1. Result.fromJson 内部触发 Toast — 数据层混入 UI 副作用 ✅ 已完成

**问题**

`Result.fromJson` 和 `Result.error` 内部直接调用 `CodeHandler.handleCode()`，而 `CodeHandler` 会调用 `ToastUtil.error()` 弹出提示。这意味着**解析 JSON 的同时就产生了 UI 操作**。

带来的后果：
- 静默请求场景（预加载、后台轮询、下拉刷新）会弹出不必要的 Toast
- 虽然有 `handleCode` / `showToast` 参数控制，但默认值是 `true`，调用方容易遗漏
- 单元测试中解析 Result 会触发 Toast 相关代码，增加测试复杂度
- 违反单一职责原则：数据解析层不应该知道 UI 的存在

**改进方案**

将 Toast 提示从 Result 解析中完全剥离，改由调用方（Controller / Service）显式决定：

```dart
// ===== result.dart =====
// 移除 CodeHandler 引用，fromJson 只做纯数据解析
factory Result.fromJson(Map<String, dynamic> json, {FromJson<T>? fromJson}) {
  final code = json['code'] ?? -1;
  final msg = json['msg'] ?? json['message'] ?? '';

  T? data;
  if (json['data'] != null && fromJson != null) {
    data = fromJson(json['data']);
  } else {
    data = json['data'] as T?;
  }

  return Result(code: code, msg: msg, data: data);
}

factory Result.error(String msg, {int code = -1}) {
  return Result(code: code, msg: msg, data: null);
}

// ===== 新增 result_extensions.dart =====
extension ResultExtension<T> on Result<T> {
  /// 如果失败则弹 Toast，返回自身方便链式调用
  Result<T> showErrorToast() {
    if (isError) {
      ToastUtil.error(msg);
    }
    return this;
  }

  /// 处理业务码（token 过期跳转等），不弹 Toast
  Result<T> handleBusinessCode() {
    CodeHandler.instance.handleCode(code, msg, showToast: false);
    return this;
  }
}

// ===== 调用方示例 =====
// Controller 中显式控制
final result = await Http.userApi.login(username, password);
result.handleBusinessCode().showErrorToast();

// 静默请求 — 不弹 Toast
final result = await Http.userApi.getUserInfo();
result.handleBusinessCode(); // 只处理 token 过期，不弹提示
```

**涉及文件**：
- `lib/http/result.dart` — 移除 CodeHandler 调用
- `lib/http/result_extensions.dart` — 新增
- `lib/http/code_handler.dart` — handleCode 方法简化
- `lib/http/http_client.dart` — xxxResult 方法的 catch 块调整
- 所有调用 Result 的 Controller / Service

---

### 2. 错误处理存在两套并行机制，可能重复提示 ✅ 已完成

**问题**

当前一个请求失败时的处理链路：

```
请求失败
  → ErrorInterceptor.onError()     将 DioException 转为 HttpException
  → HttpClient.xxxResult() catch   捕获异常，调用 _getErrorMsg(e) 取 message
  → Result.error(msg)              内部调用 CodeHandler → ToastUtil.error()
```

`ErrorInterceptor` 和 `HttpClient._getErrorMsg` 都在做"异常 → 错误信息"的转换，逻辑重复。如果将来 `ErrorInterceptor` 中也加了 Toast，就会弹两次。

**改进方案**

明确职责边界：
- `ErrorInterceptor` — **只做异常类型转换**，不做任何 UI 操作
- `HttpClient.xxxResult` — 捕获异常，提取 message，构造 `Result.error`
- Toast 提示 — 由调用方决定（配合改进 #1）

```dart
// ===== http_client.dart =====
// _getErrorMsg 改为从 HttpException 提取信息
String _getErrorMsg(dynamic e) {
  if (e is DioException && e.error is HttpException) {
    return (e.error as HttpException).message;
  }
  if (e is DioException) {
    return e.message ?? '请求失败';
  }
  return e.toString();
}
```

同时删除 `Result.error` 中的 `CodeHandler` 调用（与改进 #1 配合）。

**涉及文件**：
- `lib/http/http_client.dart`
- `lib/http/interceptors/error_interceptor.dart`
- `lib/http/result.dart`

---

### 3. BaseController 缺少 CancelToken 生命周期管理 ✅ 已完成

**问题**

用户在页面 A 触发网络请求，请求还没回来就按了返回键，页面被 pop，Controller 被 dispose。
此时请求仍在飞行，响应回来后回调里调用 `setSuccess()` / `setError()` → `notifyListeners()`，
但 Controller 已经 dispose → 抛出 `A ChangeNotifier was used after being disposed`。

为什么之前没碰到过：
- 国内服务器响应通常几百毫秒，race condition 窗口期极短
- `notifyListeners()` 在 release 模式下 dispose 后调用不会崩，只在 debug 模式打 warning
- GetX / Riverpod 等框架内部已处理生命周期，不需要手动管理
- 真正高频触发的场景比较特定：弱网 + 频繁切页面、搜索框实时搜索、大文件上传取消

作为基础架构模板，加上更严谨。

**已完成的改动**

抽取 `RequestCancelMixin`，避免 Dio 的 CancelToken 污染纯状态管理的 BaseController：

```dart
// 独立 mixin，需要网络请求的 Controller 才混入
mixin RequestCancelMixin on ChangeNotifier {
  final CancelToken cancelToken = CancelToken();

  @override
  void dispose() {
    cancelToken.cancel('Controller disposed');
    super.dispose();
  }
}

// 需要请求的 Controller
class HomeController extends BaseController<UserModel>
    with RequestCancelMixin { ... }

// 纯本地状态的 Controller 不受影响
class ThemeController extends BaseController<ThemeData> { ... }
```

**涉及文件**：
- `lib/base/request_cancel_mixin.dart` — 新增
- `lib/base/base_controller.dart` — 移除 CancelToken，恢复纯状态管理
- `lib/base/base.dart` — 导出 mixin
- `lib/pages/home/home_controller.dart` — 混入 RequestCancelMixin
- `lib/http/api/user_api.dart` — 所有方法保留 `CancelToken?` 参数
- `lib/services/user_manager.dart` — 透传 cancelToken

---

## 🟡 中优先级

### 4. HttpClient 硬单例，不利于测试和多实例场景 ✅ 已完成

**问题**

`HttpClient` 用 `static _instance` 实现单例，存在以下限制：
- 单元测试中无法替换为 mock 实例
- `HttpConfig.setBaseUrl` 直接修改运行中的 Dio 实例的 `options.baseUrl`，但拦截器不会重建
- Settings 页面改了 baseUrl 后重启丢失

**已完成的改动**

1. `HttpClient` 增加 `resetInstance()` — 关闭旧 Dio、清空单例，下次访问 `instance` 时用新配置重建
2. `HttpConfig.setBaseUrl()` — 改 baseUrl → 持久化到 StorageManager → 调 `resetInstance()` 重建实例
3. `HttpConfig.restoreBaseUrl()` — 启动时从本地存储恢复上次保存的 baseUrl
4. `Http` 入口类 — `userApi` / `client` 改为 getter，确保 reset 后拿到新实例
5. `AppInit` — 在 StorageManager 初始化后、HTTP 请求之前调用 `restoreBaseUrl()`
6. `HttpClient.resetForTesting()` — 供单元测试重置单例

Settings 页面已有 baseUrl 修改 UI（debug 模式下），调用 `HttpConfig.setBaseUrl()` 即可生效且持久化。

**涉及文件**：
- `lib/http/http_client.dart`
- `lib/http/http_config.dart`
- `lib/http/http.dart`
- `lib/app/app_init.dart`

---

### 5. 缺少请求重试机制 ✅ 已完成

**问题**

网络不稳定时（弱网、基站切换），请求直接失败，没有自动重试。用户体验差，尤其是关键操作（登录、支付确认）。

**已完成的改动**

新增 `RetryInterceptor`，对可重试的错误自动重试：
- 重试条件：超时（connect/send/receive）、连接错误、5xx 服务端错误
- 不重试：请求被 cancel、4xx 客户端错误
- 递增延迟策略：1s → 2s，避免瞬间大量重试冲击服务端
- 默认最大重试 2 次
- 重试前检查 CancelToken 是否已取消，避免页面退出后还在重试

拦截器注册在 ErrorInterceptor 之前，重试成功的请求不会被转为 HttpException。

**涉及文件**：
- `lib/http/interceptors/retry_interceptor.dart` — 新增
- `lib/http/http_client.dart` — 注册拦截器

---

### 6. Result 成功码硬编码，不够灵活 ✅ 已完成

**问题**

`Result.isSuccess` 硬编码为 `code == 0 || code == 200`。如果后端用其他值表示成功（如 `1`、`10000`），需要改源码。

**已完成的改动**

将成功码判断移到 `HttpConfig` 中，做成可配置的：

```dart
// HttpConfig
static Set<int> successCodes = {0, 200};
static bool isSuccessCode(int code) => successCodes.contains(code);

// Result / ListResult
bool get isSuccess => HttpConfig.isSuccessCode(code);
```

对接新后端时只需一行：`HttpConfig.successCodes = {0, 200, 10000};`

**涉及文件**：
- `lib/http/http_config.dart` — 新增 `successCodes` + `isSuccessCode`
- `lib/http/result.dart` — `isSuccess` 改为调用 `HttpConfig.isSuccessCode`

---

### 7. AuthInterceptor 不支持 Token 自动刷新

**问题**

当前 `AuthInterceptor` 只做 token 注入，不处理 token 过期后的自动刷新。当 access token 过期时，请求直接失败，用户被踢回登录页。如果后端支持 refresh token 机制，当前架构无法利用。

**改进方案**

```dart
// ===== auth_interceptor.dart =====
class AuthInterceptor extends QueuedInterceptor {  // 注意：用 QueuedInterceptor
  final Dio _dio;

  AuthInterceptor(this._dio);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = StorageManager.instance.getString(StorageKeys.token);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      try {
        final newToken = await _refreshToken();
        if (newToken != null) {
          // 用新 token 重试原请求
          err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
          final response = await _dio.fetch(err.requestOptions);
          handler.resolve(response);
          return;
        }
      } catch (_) {
        // refresh 也失败了，走正常错误流程
      }
    }
    handler.next(err);
  }

  Future<String?> _refreshToken() async {
    final refreshToken = StorageManager.instance.getString(StorageKeys.refreshToken);
    if (refreshToken == null) return null;

    // 用独立的 Dio 实例避免触发拦截器循环
    final refreshDio = Dio(BaseOptions(baseUrl: HttpConfig.baseUrl));
    final response = await refreshDio.post('/api/refresh-token', data: {
      'refresh_token': refreshToken,
    });

    final newToken = response.data['data']['token'] as String?;
    if (newToken != null) {
      await StorageManager.instance.setString(StorageKeys.token, newToken);
    }
    return newToken;
  }
}
```

关键点：使用 `QueuedInterceptor` 而非 `Interceptor`，确保多个并发请求同时 401 时只刷新一次 token。

**涉及文件**：
- `lib/http/interceptors/auth_interceptor.dart`
- `lib/services/storage_manager.dart` — 新增 `StorageKeys.refreshToken`

---

## 🟢 低优先级

### 8. HttpException 子类未使用 super 参数 ✅ 已完成

**问题**

Dart 3 支持 super 参数语法，分析器已提示可以简化。

**改进方案**

```dart
// 改前
class NetworkException extends HttpException {
  NetworkException({String message = '网络连接失败，请检查网络'}) : super(message: message);
}

// 改后
class NetworkException extends HttpException {
  NetworkException({super.message = '网络连接失败，请检查网络'});
}

class TimeoutException extends HttpException {
  TimeoutException({super.message = '请求超时，请稍后重试'});
}

class ServerException extends HttpException {
  ServerException({super.code, super.message = '服务器异常'});
}

class UnauthorizedException extends HttpException {
  UnauthorizedException({super.message = '登录已过期，请重新登录'}) : super(code: 401);
}
```

**涉及文件**：
- `lib/http/http_exception.dart`

---

### 9. HttpClient 中 _getErrorMsg 与 ErrorInterceptor 逻辑重复 ✅ 已完成

**问题**

`ErrorInterceptor._handleStatusCode` 和 `HttpClient._getErrorMsg` 都在做"异常 → 错误信息"的提取，逻辑分散。

**改进方案**

统一从 `HttpException` 取 message，`_getErrorMsg` 只做一件事：

```dart
String _getErrorMsg(dynamic e) {
  if (e is DioException && e.error is HttpException) {
    return (e.error as HttpException).message;
  }
  if (e is DioException) {
    return e.message ?? '请求失败';
  }
  return e.toString();
}
```

这样 `ErrorInterceptor` 负责构造 `HttpException`，`_getErrorMsg` 只负责从中取 message，职责不重叠。

**涉及文件**：
- `lib/http/http_client.dart`

---

### 10. 缺少网络连通性预检 ✅ 已完成

**问题**

断网时请求会等到超时才失败（最长 30 秒），用户体验差。

**已完成的改动**

新增 `ConnectivityInterceptor`，在请求发出前检查设备网络状态：
- 使用 `connectivity_plus` 包检测网络接口（WiFi / 移动数据）
- 完全无网络时立即返回 `NetworkException('当前无网络连接')`，不等超时
- `connectivity_plus` 检测本身失败时不阻塞请求，让 Dio 正常发出
- 注意：只检测网络接口是否可用，不保证有实际 Internet 访问（如酒店 WiFi 需要认证）

拦截器注册在最前面，无网络时后续拦截器都不会执行。

**新增依赖**：`connectivity_plus: ^6.1.4`

**涉及文件**：
- `lib/http/interceptors/connectivity_interceptor.dart` — 新增
- `lib/http/http_client.dart` — 注册拦截器
- `pubspec.yaml` — 新增依赖

---

## 补充修复

### 11. Http.userApi 每次调用都创建新实例 ✅ 已完成

**问题**

`static UserApi get userApi => UserApi(HttpClient.instance)` 每次访问都 new 一个 UserApi。
虽然当前 UserApi 很轻量，但如果未来 Api 类有缓存或状态就会出 bug。

**已完成的改动**

改为懒加载单例，通过跟踪 HttpClient 实例是否变化来决定是否重建：

```dart
static UserApi? _userApi;
static HttpClient? _lastClient;

static UserApi get userApi {
  if (_userApi == null || _lastClient != HttpClient.instance) {
    _userApi = UserApi(HttpClient.instance);
    _lastClient = HttpClient.instance;
  }
  return _userApi!;
}
```

正常使用时复用同一个 UserApi 实例，`resetInstance()` 后自动重建。
为后续 Api 层加缓存预留了空间。

**涉及文件**：
- `lib/http/http.dart`

---

### 12. BaseController 和 BaseListController 大量重复代码 ✅ 已完成

**问题**

两个类有几乎完全相同的状态管理逻辑（`_state`、`_errorMsg`、`setLoading()`、`setError()`、`isLoading` 等），
违反 DRY 原则。如果以后要加一个新状态（比如 `PageState.unauthorized`），需要改两个地方。

**已完成的改动**

抽取 `_BaseStateController` 私有基类，封装公共逻辑：

```
_BaseStateController (私有，不对外暴露)
  ├── state / errorMsg / setLoading / setError / setEmpty / isXxx
  ├── loadData() / refresh()
  │
  ├── BaseController<T>    — 单对象：data / setSuccess / reset
  └── BaseListController<T> — 分页列表：list / page / setSuccess / appendData / loadMore / reset
```

`BasePage<T extends BaseController>` 和 `BaseListPage<T extends BaseListController>` 的类型约束不变，
外部调用方式完全不变，纯内部重构。

**涉及文件**：
- `lib/base/base_controller.dart`

---

### 13. loadMore 页码回退依赖隐式契约 ✅ 已完成

**问题**

`loadMore` 里 `await loadData()` 后通过检查 `_state == PageState.error` 判断是否回退页码，
但 `loadData()` 是子类实现的，如果子类忘了调 `setError()`，页码就不会回退。
更糟的是如果 `loadData()` 直接抛异常，页码也不会回退。

**已完成的改动**

`loadMore` 用 try-catch 包裹 `loadData()`，不再完全依赖子类调 `setError`：

```dart
bool failed = false;
try {
  await loadData();
  failed = _state == PageState.error;
} catch (_) {
  failed = true;
  _isLoadingMore = false;
}
if (failed) _page--;
```

三种失败场景都能回退：子类调了 setError、子类抛异常、子类既没 setError 也没 setSuccess。

---

### 14. ConnectivityInterceptor 每次请求都 new + async 开销 ✅ 已完成

**问题**

每次请求都 `await Connectivity().checkConnectivity()`，有两个问题：
- 每次 new 一个 Connectivity 实例
- async onRequest 会给每个请求增加一次异步调度的延迟

**已完成的改动**

改为监听模式缓存网络状态：
- 构造时初始检测一次 + 订阅 `onConnectivityChanged`
- `onRequest` 变成同步方法，直接读缓存判断，零额外开销
- 网络状态变化时自动更新缓存

---

### 15. 网络层硬编码中文

**现状**

`HttpException` 子类和 `ErrorInterceptor` 里的默认错误信息是中文。
当前 `ErrorInterceptor` 已优先使用后端返回的 message，中文只是兜底。

**处理方式**

已在 `HttpException` 注释中说明：网络层提供默认中文 message 作为兜底，
UI 层可根据 `code` 做国际化翻译覆盖。如果后续有多语言需求，
在 UI 层根据 `HttpException.code` 或 `Result.code` 查 `AppLocalizations` 即可，
不需要改网络层。

---

### 16. _pageSize 不可配置 ✅ 已完成

**问题**

`_pageSize` 是 `final int _pageSize = 20`，不同列表没法自定义。

**已完成的改动**

改为构造函数参数：

```dart
abstract class BaseListController<T> extends _BaseStateController {
  BaseListController({int pageSize = 20}) : _pageSize = pageSize;
  // ...
}

// 使用
class OrderListController extends BaseListController<Order> {
  OrderListController() : super(pageSize: 10);
}
```

---

## 改进路线图

```
第一阶段（核心修复）✅ 已完成
  ├── ✅ #1 Result 剥离 Toast 副作用
  ├── ✅ #2 统一错误处理出口
  └── ✅ #3 CancelToken 生命周期管理

第二阶段（能力增强）
  ├── ✅ #4 HttpClient 可测试化 + baseUrl 持久化
  ├── ✅ #5 请求重试机制
  ├── ✅ #6 成功码可配置
  └── #7 Token 自动刷新

第三阶段（细节优化）
  ├── ✅ #8 super 参数语法
  ├── ✅ #9 错误提取逻辑去重
  └── ✅ #10 网络连通性预检
```
