# 项目架构指南

> 本文档是与 AI 协作开发时的上下文参考。
> 包含网络层、状态管理层的架构设计、约定和注意事项。
> 修改相关代码前请先阅读对应章节。

---

## 一、项目概览

Flutter 基础架构项目，采用 Provider + ChangeNotifier 状态管理，Dio 网络请求，go_router 路由。

```
lib/
├── app/           # 应用初始化
├── base/          # 状态管理基类
├── http/          # 网络层（本文档重点）
├── l10n/          # 国际化
├── models/        # 数据模型
├── pages/         # 页面
├── providers/     # Provider（主题、语言）
├── router/        # 路由
├── services/      # 业务服务（UserManager、StorageManager）
├── theme/         # 主题样式
├── utils/         # 工具类
└── widgets/       # 通用组件

sync_api/          # ApiFox 接口同步工具（独立脚本）
```

---

## 二、网络层架构

### 2.1 目录结构

```
lib/http/
├── api/
│   └── user_api.dart              # 手写的 API 接口定义
├── interceptors/
│   ├── connectivity_interceptor.dart  # 网络预检（监听模式缓存状态）
│   ├── auth_interceptor.dart          # Token 注入
│   ├── log_interceptor.dart           # 请求日志
│   ├── retry_interceptor.dart         # 自动重试（超时/5xx）
│   └── error_interceptor.dart         # DioException → HttpException
├── code_handler.dart              # 业务状态码全局处理（token 过期跳转）
├── http_client.dart               # Dio 封装 + Result 请求方法
├── http_config.dart               # 超时、baseUrl、成功码等配置
├── http_exception.dart            # 自定义异常体系
├── http.dart                      # 统一入口 + barrel export
└── result.dart                    # Result<T> / ListResult<T> 响应封装
```

### 2.2 请求流程

```
调用方 (Controller / Service)
  │
  ▼
Http.userApi.getUserInfo(cancelToken: cancelToken)
  │
  ▼
UserApi → HttpClient.getResult('/api/user/info', fromJsonT: UserModel.fromJson)
  │
  ▼
Dio 拦截器链（顺序不可随意调整）：
  1. ConnectivityInterceptor  — 无网络立即失败（同步读缓存，零开销）
  2. AuthInterceptor          — 注入 Bearer Token
  3. HttpLogInterceptor       — 打印请求/响应日志
  4. RetryInterceptor         — 超时和 5xx 自动重试（最多 2 次，递增延迟）
     ↳ 重试时 dio.fetch() 重走整条链 1→2→3→4→5
       通过 _retryCountKey 计数防止无限循环
  5. ErrorInterceptor         — DioException → HttpException（优先用后端 message）
  │
  ▼
HttpClient.catch → Result.error(msg)  或  Result.fromJson(response)
  │
  ▼
Result.fromJson 内部：
  - CodeHandler.handleCode(code, msg)  → 仅处理 token 过期跳转，不弹 Toast
  - fromJsonT(json['data'])            → 解析失败时打印详细日志，data 保持 null
  │
  ▼
调用方拿到 Result<T>，根据 isSuccess / isError 自行决定 UI 行为
```

### 2.3 核心设计原则

**网络层不做任何 UI 操作**

Result 解析、CodeHandler、ErrorInterceptor 都不弹 Toast。
Toast 提示由 Controller / Page 根据 `result.isError` 自行决定。
这样静默请求（预加载、后台轮询）不会弹出不必要的提示。

**错误处理单一出口**

```
ErrorInterceptor: DioException → HttpException（唯一的映射点，优先用后端 message）
HttpClient.catch: HttpException.message → Result.error(msg)（只取值，不映射）
调用方: result.isError → 自行决定是否弹 Toast
```

**解析失败详细日志**

`Result.fromJson` 的 fromJson 回调用 try-catch 包裹，解析失败时打印：
- 目标类型（如 `UserModel`）
- 原始 JSON 数据
- 具体错误信息和堆栈

Model 层的 `_parse<T>` 方法在字段类型不匹配时打印字段名、期望类型、实际类型。
服务端改字段时能快速定位。

### 2.4 关键配置

**HttpConfig**（`lib/http/http_config.dart`）

| 配置项 | 默认值 | 说明 |
|--------|--------|------|
| baseUrl | `https://api.example.com` | 可通过 `setBaseUrl()` 运行时修改，自动持久化 + 重建 HttpClient |
| connectTimeout | 30s | |
| receiveTimeout | 30s | |
| sendTimeout | 30s | |
| successCodes | `{0, 200}` | `Result.isSuccess` 的判断依据，可按后端约定修改 |
| enableLog | true | 控制 HttpLogInterceptor 是否输出 |

**baseUrl 修改流程**：
1. `HttpConfig.setBaseUrl(url)` → 更新内存值 → 持久化到 StorageManager → `HttpClient.resetInstance()`
2. 下次访问 `HttpClient.instance` 时用新 baseUrl 重建 Dio + 全部拦截器
3. App 启动时 `HttpConfig.restoreBaseUrl()` 从本地存储恢复

**CodeHandler**（`lib/http/code_handler.dart`）

只处理需要全局拦截的业务码，当前仅 token 过期（401/402）→ 触发 `onTokenExpired` 回调。
回调在 `AppInit._setupGlobalCallbacks()` 中注册，执行 logout + 跳登录页。
不弹 Toast，不做其他 UI 操作。

### 2.5 HttpClient 方法清单

| 方法 | 返回类型 | 说明 |
|------|----------|------|
| `getResult` | `Result<T>` | GET 请求 |
| `postResult` | `Result<T>` | POST 请求 |
| `putResult` | `Result<T>` | PUT 请求 |
| `deleteResult` | `Result<T>` | DELETE 请求 |
| `getListResult` | `ListResult<T>` | GET 列表请求 |
| `postListResult` | `ListResult<T>` | POST 列表请求 |
| `upload` | `Response` | 文件上传（不走 Result 封装） |
| `download` | `Response` | 文件下载 |

所有 Result 系列方法的反序列化参数名为 `fromJsonT`（与 sync_api 生成代码对齐）。

### 2.6 与 sync_api 的关系

`sync_api/` 是从 ApiFox 同步接口的代码生成工具，生成产物在 `lib/rpc/<service_name>/`。

生成的 API 函数直接调用 `HttpClient.instance.postResult()`：
```dart
Future<Result<FooResponse>> $apiFooBar(ApiFooBarRequest request) async {
  return HttpClient.instance.postResult(
    '/api/foo/bar',
    data: request.toJson(),
    fromJsonT: FooResponse.fromJson,
  );
}
```

生成的模型使用 Freezed + JsonSerializable，`fromJson` 签名为 `Map<String, Object?> → T`，
与 `FromJson<T>` typedef（`dynamic → T`）兼容。

### 2.7 新增 API 接口的步骤

**手写方式**（适合少量接口）：

1. 在 `lib/http/api/` 下新建或修改 Api 类
2. 方法签名参考 `user_api.dart`，所有方法加 `CancelToken? cancelToken` 参数
3. 在 `Http` 类中注册（懒加载 getter）

**sync_api 方式**（适合批量同步）：

1. 配置 `.env.apifox`
2. 运行 `dart run sync_api/main.dart`
3. 生成的代码在 `lib/rpc/` 下，直接可用

---

## 三、状态管理层

### 3.1 类继承关系

```
_BaseStateController (私有基类，不对外暴露)
  ├── state / errorMsg / setLoading / setError / setEmpty / isXxx
  ├── loadData() (抽象) / refresh()
  │
  ├── BaseController<T>        — 单对象数据
  │   ├── data / setSuccess / reset
  │   └── 子类示例: HomeController
  │
  └── BaseListController<T>    — 分页列表数据
      ├── list / page / pageSize / total / hasMore
      ├── setSuccess / appendData / reset / refresh / loadMore
      ├── pageSize 可通过构造函数自定义: super(pageSize: 10)
      └── 子类示例: OrderListController

RequestCancelMixin (独立 mixin，按需混入)
  ├── cancelToken
  └── dispose 时自动 cancel
```

### 3.2 使用约定

**需要网络请求的 Controller**：混入 `RequestCancelMixin`，请求时传 `cancelToken`

```dart
class HomeController extends BaseController<UserModel>
    with RequestCancelMixin {
  @override
  Future<void> loadData() async {
    setLoading();
    final result = await UserManager.instance.fetchUserInfo(
      cancelToken: cancelToken,
    );
    if (result.isSuccess) {
      setSuccess(result.data);
    } else {
      setError(result.msg);
    }
  }
}
```

**纯本地状态的 Controller**：不需要混入，保持干净

```dart
class ThemeController extends BaseController<ThemeData> {
  @override
  Future<void> loadData() async { ... }
}
```

### 3.3 loadMore 页码回退机制

`BaseListController.loadMore()` 先 `_page++` 再 `await loadData()`。
如果加载失败（子类调了 `setError` 或 `loadData` 抛异常），页码自动回退。
这确保下次 loadMore 会重新请求同一页，不丢数据。

子类在 `loadData()` 中应该：
- 成功时调 `appendData()` 或 `setSuccess()`
- 失败时调 `setError(msg)`

### 3.4 pageSize 自定义

```dart
class OrderListController extends BaseListController<Order> {
  OrderListController() : super(pageSize: 10);
}
```

---

## 四、Model 层约定

### 4.1 fromJson 解析安全

Model 的 `fromJson` 应该用 try-catch 包裹，解析失败时打印类名和原始数据后 rethrow：

```dart
factory UserModel.fromJson(dynamic json) {
  final map = json as Map<String, dynamic>;
  try {
    return UserModel(
      id: _parse<int>(map, 'id', fallback: 0),
      username: _parse<String>(map, 'username', fallback: ''),
    );
  } catch (e, stackTrace) {
    Log.e('🔴 [UserModel.fromJson] 解析失败\n   原始数据: $map\n   错误: $e', e, stackTrace);
    rethrow;
  }
}
```

`_parse<T>` 方法在字段类型不匹配时打印字段名、期望类型、实际类型，并尝试常见的兼容转换（String→int、int→double 等）。

### 4.2 Freezed 模型（sync_api 生成）

sync_api 生成的模型使用 Freezed 3.0 Classic classes 语法，`fromJson` 由 json_serializable 生成。
解析错误会被 `Result.fromJson` 的 try-catch 兜底，打印目标类型和原始数据。

---

## 五、异常体系

```
HttpException (基类)
  ├── code: int?       — 程序判断用
  ├── message: String  — 用户提示（默认中文兜底，UI 层可按 code 国际化覆盖）
  │
  ├── NetworkException     — 无网络 / DNS 失败
  ├── TimeoutException     — 连接/发送/接收超时
  ├── ServerException      — 5xx
  └── UnauthorizedException — 401
```

ErrorInterceptor 构造 HttpException 时优先使用后端返回的 `msg` / `message` 字段，
只有后端没返回时才用默认中文。

---

## 六、注意事项

1. **拦截器顺序不可随意调整**。RetryInterceptor 必须在 ErrorInterceptor 之前，
   ConnectivityInterceptor 必须在最前面。详见 `http_client.dart` 中的注释。

2. **Api 方法都要加 `CancelToken? cancelToken` 参数**，Service 层透传，
   Controller 通过 `RequestCancelMixin.cancelToken` 传入。

3. **Result 解析层不弹 Toast**。CodeHandler 只处理 token 过期跳转。
   Toast 由调用方决定。

4. **成功码可配置**。`HttpConfig.successCodes` 默认 `{0, 200}`，
   对接新后端时一行修改：`HttpConfig.successCodes = {0, 200, 10000};`

5. **baseUrl 运行时可改**（仅非生产环境）。Settings 页面调 `HttpConfig.setBaseUrl()`，
   自动持久化 + 重建 HttpClient。`HttpConfig.resetBaseUrl()` 恢复为当前环境默认值。
   生产环境始终使用 `EnvConfig.baseUrl`（编译期注入）。

6. **网络层默认中文 message 是兜底**。如果有多语言需求，
   UI 层根据 `HttpException.code` 或 `Result.code` 查 `AppLocalizations` 覆盖即可。

---

## 七、环境配置

项目通过 `--dart-define-from-file` 在编译期注入环境变量，支持 dev / staging / prod 三套环境。

### 7.1 配置文件

```
env/
├── dev.json       # 开发环境（默认）
├── staging.json   # 预发布环境
└── prod.json      # 生产环境
```

每个文件的结构：

```json
{
  "ENV": "dev",
  "BASE_URL": "https://dev-api.example.com",
  "APP_NAME": "Base Architecture Dev",
  "ENABLE_LOG": true,
  "ENABLE_PERFORMANCE": false
}
```

### 7.2 运行 & 构建

```bash
# 开发环境（默认，不传参也是 dev）
flutter run --dart-define-from-file=env/dev.json

# 预发布环境
flutter run --dart-define-from-file=env/staging.json

# 生产环境构建
flutter build apk --dart-define-from-file=env/prod.json
flutter build ios --dart-define-from-file=env/prod.json
```

### 7.3 代码中使用

```dart
import 'package:base_architecture/config/env_config.dart';

// 判断环境
if (EnvConfig.isDev) { ... }
if (EnvConfig.isProd) { ... }
if (EnvConfig.isDebugAllowed) { /* dev 和 staging 都为 true */ }

// 读取配置
EnvConfig.baseUrl      // https://dev-api.example.com
EnvConfig.appName      // Base Architecture Dev
EnvConfig.enableLog    // true
EnvConfig.envName      // dev
```

### 7.4 配置流转关系

```
env/dev.json
  ↓ --dart-define-from-file
EnvConfig（编译期常量）
  ↓ 默认值
HttpConfig._baseUrl
  ↓ restoreBaseUrl()（非 prod 环境从本地存储恢复覆盖值）
HttpConfig.baseUrl（运行时实际值）
  ↓
HttpClient / Dio
```

- **生产环境**：`HttpConfig.restoreBaseUrl()` 不生效，始终使用编译期注入的值
- **非生产环境**：Settings 页面可临时修改 baseUrl，修改持久化到本地存储，`resetBaseUrl()` 可恢复默认

### 7.5 添加新环境变量

1. 在 `env/*.json` 中添加新字段
2. 在 `lib/config/env_config.dart` 中添加对应常量和 getter：

```dart
static const String _sentryDsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');
static String get sentryDsn => _sentryDsn;
```

---

## 八、全局异常捕获

项目通过 `GlobalErrorHandler` 统一捕获三类未处理异常：

| 类型 | 来源 | 示例 |
|---|---|---|
| Flutter Framework | Widget build / layout / paint | `setState after dispose` |
| Dart Zone | 未处理的 Future 异常 | `Unhandled Exception in async` |
| Platform Dispatcher | 平台通道错误 | `MissingPluginException` |

### 8.1 默认行为

- 所有异常通过 `Log.f` 记录到控制台
- Debug 模式下 Flutter 异常保留红屏提示
- 异常不会导致应用崩溃（已被捕获）

### 8.2 接入异常上报服务

在 `AppInit.init()` 之后、`runApp` 之前注册回调：

```dart
// 接入 Sentry
GlobalErrorHandler.onError = (error, stackTrace, context) async {
  await Sentry.captureException(error, stackTrace: stackTrace);
};

// 接入 Firebase Crashlytics
GlobalErrorHandler.onError = (error, stackTrace, context) async {
  await FirebaseCrashlytics.instance.recordError(error, stackTrace);
};

// 自建上报服务
GlobalErrorHandler.onError = (error, stackTrace, context) async {
  await YourErrorReporter.report(
    error: error,
    stackTrace: stackTrace,
    extra: {'context': context, 'env': EnvConfig.envName},
  );
};
```

### 8.3 初始化流程

```
WidgetsFlutterBinding.ensureInitialized()
  ↓
GlobalErrorHandler.init()          ← 注册 FlutterError.onError + PlatformDispatcher.onError
  ↓
StorageManager.init()
  ↓
其他服务初始化...
  ↓
GlobalErrorHandler.runGuarded()    ← runZonedGuarded 包裹 runApp
```

---

## 九、国际化（i18n）

项目使用 `flutter gen-l10n` 官方方案，翻译文本在 ARB 文件中定义，编译期自动生成强类型的 `AppLocalizations` 类。

### 9.1 目录结构

```
lib/l10n/
├── app_zh.arb                          # 中文翻译（模板文件）
├── app_en.arb                          # 英文翻译
└── generated/                          # 自动生成（不要手动修改）
    ├── app_localizations.g.dart        # AppLocalizations 抽象类
    ├── app_localizations_zh.g.dart     # 中文实现
    └── app_localizations_en.g.dart     # 英文实现
```

### 9.2 添加新翻译

1. 在 `lib/l10n/app_zh.arb`（模板文件）中添加 key：

```json
{
  "orderList": "订单列表",
  "orderCount": "共 {count} 条订单",
  "@orderCount": {
    "placeholders": {
      "count": { "type": "int" }
    }
  }
}
```

2. 在 `lib/l10n/app_en.arb` 中添加对应翻译：

```json
{
  "orderList": "Order List",
  "orderCount": "{count} orders"
}
```

3. 运行生成命令：

```bash
flutter gen-l10n
```

4. 在代码中使用（编译期类型安全）：

```dart
import 'package:base_architecture/l10n/generated/app_localizations.g.dart';

final l10n = AppLocalizations.of(context);
Text(l10n.orderList);           // 编译期检查，拼错会报错
Text(l10n.orderCount(42));      // 支持参数插值，类型安全
```

### 9.3 添加新语言

1. 创建 `lib/l10n/app_ja.arb`（以日语为例）
2. 翻译所有 key
3. 运行 `flutter gen-l10n`
4. 生成的 `AppLocalizations.supportedLocales` 会自动包含新语言

### 9.4 配置说明

`l10n.yaml`：

| 配置项 | 值 | 说明 |
|---|---|---|
| `arb-dir` | `lib/l10n` | ARB 文件目录 |
| `template-arb-file` | `app_zh.arb` | 模板文件（必须包含所有 key） |
| `output-dir` | `lib/l10n/generated` | 生成文件输出目录 |
| `output-class` | `AppLocalizations` | 生成的类名 |
| `nullable-getter` | `false` | getter 返回非空类型 |

---

## 十、待办项

- [ ] Token 自动刷新（AuthInterceptor 改用 QueuedInterceptor + refresh token）— 取决于后端是否支持
- [ ] Api 接口数据缓存机制
