# 架构改进计划

> 本文档基于当前项目现状，按优先级列出待改进项。每项包含问题描述、改进方案和预估影响范围。
>
> ✅ 已完成 ｜ 🔴 高优先级 ｜ 🟡 中优先级 ｜ 🟢 低优先级

---

## ✅ 已完成

### 1. Result / ApiResponse 职责重叠 + 泛型假类型

**问题**：`ApiResponse` 和 `Result` 功能重复，且 `Result<T>` 的泛型是假的——`fromJson` 内部做 `json['data'] as T?`，T 永远是 dynamic。

**已完成的改动**：
- 删除 `ApiResponse`，统一使用 `Result`
- 引入 `FromJson<T>` typedef，`Result.fromJson` 和 `ListResult.fromJson` 支持传入反序列化函数
- `HttpClient` 所有 `xxxResult` 方法透传 `fromJson` 参数
- `UserApi` 全部返回强类型（`Result<LoginResult>`、`Result<UserModel>` 等）
- `UserManager` 不再手动 cast，直接使用强类型 data
- 新增 `LoginResult` 模型

**涉及文件**：
- `lib/http/result.dart`
- `lib/http/api_response.dart`（已删除）
- `lib/http/http.dart`
- `lib/http/http_client.dart`
- `lib/http/api/user_api.dart`
- `lib/models/user_model.dart`
- `lib/services/user_manager.dart`

---

## 🔴 高优先级

### 2. CodeHandler 在数据层弹 Toast — 职责越界

**问题**：`Result.fromJson` 和 `Result.error` 内部调用 `CodeHandler.handleCode`，而 `CodeHandler` 直接调用 `ToastUtil.error`。网络层在操作 UI，导致：
- 无法静默请求（预加载、轮询场景会弹出不必要的 Toast）
- 错误被多次提示（ErrorInterceptor 处理一次，Result 又处理一次）
- 单元测试困难

**改进方案**：
1. `CodeHandler.handleCode` 只做逻辑判断（token 过期跳转等），不弹 Toast
2. `Result.fromJson` 默认不触发 UI 副作用
3. 由 Controller 层或 UI 层根据 `result.isError` 决定是否弹 Toast
4. 提供一个可选的 `ResultExtension`，方便 UI 层一行调用：
   ```dart
   final result = await Http.userApi.getUserInfo();
   result.showErrorToast(); // 显式调用，而非隐式触发
   ```

**涉及文件**：
- `lib/http/result.dart`
- `lib/http/code_handler.dart`
- `lib/utils/toast_util.dart`
- 所有调用 `Result` 的 Controller / Page

---

### 3. BaseController 缺少请求取消管理

**问题**：每个 `HttpClient` 方法都接受 `CancelToken`，但没有页面级别的自动取消。用户离开页面后请求仍在飞行，回调可能操作已 dispose 的 Controller，导致异常。

**改进方案**：
```dart
abstract class BaseController<T> extends ChangeNotifier {
  final CancelToken _cancelToken = CancelToken();
  CancelToken get cancelToken => _cancelToken;

  @override
  void dispose() {
    _cancelToken.cancel('Controller disposed');
    super.dispose();
  }
}
```
子类在请求时传入 `cancelToken`，页面销毁时自动取消所有进行中的请求。

**涉及文件**：
- `lib/base/base_controller.dart`
- 所有 Controller 子类

---

### 4. 缺少环境配置机制 ✅ 已完成

**问题**：`HttpConfig.baseUrl` 硬编码为 `https://api.example.com`，没有 dev / staging / prod 环境切换。Settings 页面的 baseUrl 修改只在运行时生效，重启丢失。

**改进方案**：
1. 使用 `--dart-define` 或 `--dart-define-from-file` 注入环境变量
2. 新建 `lib/config/env_config.dart`：
   ```dart
   class EnvConfig {
     static const String env = String.fromEnvironment('ENV', defaultValue: 'dev');
     static const String baseUrl = String.fromEnvironment('BASE_URL', defaultValue: 'https://dev-api.example.com');
   }
   ```
3. 提供 `env/dev.json`、`env/prod.json` 配置文件
4. `HttpConfig` 从 `EnvConfig` 读取默认值

**新增文件**：
- `lib/config/env_config.dart`
- `env/dev.json`
- `env/prod.json`

**涉及文件**：
- `lib/http/http_config.dart`

---

### 5. 缺少全局异常捕获 ✅ 已完成

**问题**：没有 `FlutterError.onError` 和 `runZonedGuarded` 的配置。未捕获的异常会导致应用崩溃，且没有错误上报通道。

**改进方案**：
```dart
void main() async {
  await AppInit.init();

  FlutterError.onError = (details) {
    Log.f('Flutter Error', details.exception, details.stack);
    // 上报到 Sentry / Crashlytics
  };

  runZonedGuarded(() {
    runApp(const MyApp());
  }, (error, stack) {
    Log.f('Uncaught Error', error, stack);
    // 上报到 Sentry / Crashlytics
  });
}
```

**涉及文件**：
- `lib/main.dart`
- `lib/app/app_init.dart`（可选：新增 `AppInit.initErrorHandler`）

---

## 🟡 中优先级

### 6. BaseController 和 BaseListController 大量重复代码

**问题**：两个 Controller 有几乎一样的 state / errorMsg / setLoading / setError 逻辑，约 40 行重复。

**改进方案**：
抽取 `PageStateMixin`：
```dart
mixin PageStateMixin on ChangeNotifier {
  PageState _state = PageState.initial;
  String _errorMsg = '';

  PageState get state => _state;
  String get errorMsg => _errorMsg;
  bool get isLoading => _state == PageState.loading;
  bool get isSuccess => _state == PageState.success;
  bool get isError => _state == PageState.error;
  bool get isEmpty => _state == PageState.empty;

  void setLoading() { _state = PageState.loading; notifyListeners(); }
  void setError(String msg) { _errorMsg = msg; _state = PageState.error; notifyListeners(); }
}
```
`BaseController` 和 `BaseListController` 都 `with PageStateMixin`。

**涉及文件**：
- `lib/base/base_controller.dart`
- 新增 `lib/base/page_state_mixin.dart`

---

### 7. UserManager 不是 ChangeNotifier

**问题**：`UserManager` 管理登录状态和用户信息，但不通知 UI。登出后依赖用户信息的页面不会自动刷新，只能靠路由跳转"逃避"。已定义的 `UserLogoutEvent` / `UserLoginEvent` 也没有被使用。

**改进方案**（二选一）：
- **方案 A**：让 `UserManager` 继承 `ChangeNotifier`，注册到 Provider 树
- **方案 B**：在 login / logout 时通过 EventBus 发送事件，页面监听刷新

推荐方案 A，与现有 Provider 体系一致。

**涉及文件**：
- `lib/services/user_manager.dart`
- `lib/app/app_init.dart`
- `lib/main.dart`

---

### 8. 国际化方案缺少编译期检查 ✅ 已完成

**问题**：当前 i18n 是手写 `Map<String, String>`，key 是字符串。拼错 key 编译不报错，运行时才发现。不支持参数插值。已依赖 `intl` 包但没用它的代码生成。

**改进方案**：
1. 迁移到 `flutter gen-l10n`（官方方案）
2. 创建 `lib/l10n/app_zh.arb` 和 `lib/l10n/app_en.arb`
3. 在 `l10n.yaml` 中配置生成
4. 生成的 `AppLocalizations` 是强类型的，编译期就能发现缺失翻译
5. 支持参数插值：`"welcome_user": "欢迎你，{name}"`

**涉及文件**：
- `lib/l10n/` 目录重构
- `l10n.yaml`（新增）
- `lib/main.dart`
- 所有使用 `AppLocalizations` 的页面（API 不变，迁移成本低）

---

### 9. HttpClient 单例无法重置和测试

**问题**：`HttpClient` 是硬编码单例，无法在测试中 mock，切换 baseUrl 后拦截器不会重建。

**改进方案**：
1. 提供 `HttpClient.reset()` 方法重建实例
2. 通过依赖注入获取 HttpClient（配合 get_it 或 Provider）
3. 定义 `abstract class IHttpClient`，方便测试时替换

**涉及文件**：
- `lib/http/http_client.dart`
- `lib/http/http.dart`

---

## 🟢 低优先级

### 10. 缺少统一的图片加载方案

**问题**：`HomePage` 中直接使用 `Image.network`，没有缓存、占位图、错误图的统一处理。

**改进方案**：
- 引入 `cached_network_image` 包
- 封装 `AppImage` 组件，统一处理 placeholder / error / cache

---

### 11. 缺少表单验证工具

**问题**：`LoginPage` 的验证逻辑是内联的，无法复用。

**改进方案**：
- 新建 `lib/utils/validators.dart`，提供常用验证器：
  ```dart
  class Validators {
    static String? required(String? value, {String? message});
    static String? email(String? value);
    static String? phone(String? value);
    static String? minLength(String? value, int min);
    static String? maxLength(String? value, int max);
  }
  ```

---

### 12. 缺少网络状态监听

**问题**：没有离线检测和提示，断网时用户只能看到请求超时错误。

**改进方案**：
- 引入 `connectivity_plus` 包
- 封装 `NetworkMonitor` 服务
- 在 `AppInit` 中初始化，提供全局网络状态流

---

### 13. 缺少页面生命周期封装

**问题**：没有 `WidgetsBindingObserver` 的封装，前后台切换时无法统一处理（如暂停轮询、刷新 token）。

**改进方案**：
- 在 `BaseController` 或 `BasePage` 中集成 `WidgetsBindingObserver`
- 提供 `onResume` / `onPause` 回调

---

### 14. 路由守卫被注释

**问题**：`AppRouter` 中的登录验证逻辑被注释掉了，缺少角色/权限的抽象。

**改进方案**：
- 恢复路由守卫
- 抽象权限检查接口，支持角色级别的路由控制
- 配合 `UserManager` 的登录状态使用

---

## 改进路线图

```
第一阶段（基础稳固）
  ├── ✅ Result 强类型改造
  ├── ✅ 环境配置
  ├── ✅ 全局异常捕获
  ├── #2 CodeHandler 解耦 UI
  ├── #3 CancelToken 自动管理
  └── #5 全局异常捕获

第二阶段（开发体验）
  ├── ✅ i18n 迁移 gen-l10n
  ├── #6 Controller 去重
  └── #9 HttpClient 可测试化

第三阶段（功能完善）
  ├── #7 UserManager 响应式
  ├── #10 图片加载
  ├── #11 表单验证
  ├── #12 网络状态
  ├── #13 生命周期
  └── #14 路由守卫
```
