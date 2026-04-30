# ApiFox 同步脚本

## 简介

用于从 ApiFox 导出 OpenAPI 文档，并自动生成 RPC API 文件与 Freezed 模型文件，同时执行格式化与 build_runner。

## 目录结构

- main.dart：入口脚本，负责流程编排。
- cli.dart：命令行参数解析与项目根目录定位。
- dotenv.dart：读取 .env.apifox 配置。
- apifox_client.dart：请求 ApiFox 导出 OpenAPI。
- generator.dart：核心生成逻辑。
- schema.dart：Schema 解析、引用收集、字段解析。
- dart_writer.dart：Dart 代码写入辅助。
- command_runner.dart：外部命令执行与输出展示。
- utils.dart：通用工具函数。

## 前置准备

1. 在项目根目录创建 .env.apifox 文件。
2. 写入以下配置：

```text
APIFOX_PROJECT_ID=你的项目ID
APIFOX_FOLDER_ID=你的目录ID
APIFOX_API_TOKEN=你的Token
```

## 运行方式

在项目根目录执行：

```bash
dart run scripts/sync_api/main.dart
```

## 可选参数

- --clean-build：清理旧生成目录后再生成。
- --filter pathPrefix：仅同步指定路径前缀的接口。
- -h, --help：显示帮助信息。

示例：

```bash
dart run scripts/sync_api/main.dart --filter /api/passport/
```

## 生成内容

- lib/rpc/SERVICE_NAME/ 下生成 API 文件。
- lib/rpc/SERVICE_NAME/models 下生成模型文件。

## 关键逻辑说明

- data 直接是 $ref 时，不生成 Response 类，直接使用引用模型的 fromJson。
- 别名 schema（仅包含 $ref/title/description）会保留别名名称，但字段来自引用对象。
- 输出日志会把绝对路径改成相对路径，便于阅读。

## Flight 生成逻辑与设计思路

RPC 入口文件由 sync_api 生成，核心产物是 [lib/rpc/flight/flight.dart](lib/rpc/flight/flight.dart)。
生成逻辑主要在 [scripts/sync_api/generator.dart](scripts/sync_api/generator.dart) 与
[scripts/sync_api/schema.dart](scripts/sync_api/schema.dart)。

### 设计目标

1) **业务开发只需要记住 `flight`**

文件里会生成一个默认实例 `flight`，大多数调用直接用它即可。
当需要统一设置超时、重试、请求头等参数时，业务创建 `Flight(...)` 实例，
参数会在该实例的所有接口调用中生效。

2) **调用参数与 `NocnokApi.call(...)` 对齐**

`Flight` 构造函数接收的参数与 `NocnokApi.call(...)` 的可选参数一致，
包括 `timeout`、`extra`、`headers`、`contentType`、`retryCount`、`retryAvoidanceUnit`、`retryMaxDelay`。
这保证了业务层的调用方式统一、可预期。

3) **接口方法是实例方法，而非静态方法**

`Flight` 的接口方法是实例方法，目的是复用构造参数，避免业务代码
在每次调用时重复传递相同的可选参数。

### 生成流程概览

1) **读取 OpenAPI**

sync_api 从 ApiFox 导出 OpenAPI，并读取 `paths` 与 `components.schemas`。
入口脚本位于 [scripts/sync_api/main.dart](scripts/sync_api/main.dart)。

2) **解析接口与模型**

- `paths` 中的 `post` 用于生成 API 文件与 `Flight` 的方法签名。
- `components.schemas` 用于生成模型与枚举。
- alias schema 只包含 `$ref/title/description` 时，名称会保留，字段来自引用对象。
- `anyOf`/`oneOf` 用于 union 模型；union 的成员字段参与依赖收集。

3) **生成 API 文件**

每个接口会生成一个 `NocnokApi` 实例变量与请求/响应模型：

- file: [lib/rpc/SERVICE_NAME/apis/.../*.api.dart](lib/rpc)
- variable: `$apiFooBar`
- model: `ApiFooBarRequest` / `ApiFooBarResponse`（当 data 直接是 `$ref` 时不生成 Response）

4) **生成 Flight 聚合类**

`generator.dart` 会扫描所有生成的 API 文件，输出 [lib/rpc/flight/flight.dart](lib/rpc/flight/flight.dart)：

- 导入所有 API 与所需模型。
- 生成 `Flight` 类与默认实例 `flight`。
- `Flight` 构造函数接收可选调用参数，并在每个方法中透传到 `$apiXxx(...)` 的调用中。

5) **依赖收集与模型生成**

`schema.dart` 负责解析字段类型与引用：

- 普通字段直接生成模型引用。
- union 字段（anyOf/oneOf）会展开成员模型引用，确保所有成员都生成。
- 引用的 schema 会放入 `usedSchemas`，由 `ComponentGenerator` 输出到 lib/rpc/SERVICE_NAME/models。

6) **格式化与 build_runner**

生成完成后会执行 `dart format` 与 `build_runner`，保证 Freezed/JsonSerializable 生成代码同步更新。

## 常见问题

- 如果提示缺少 .env.apifox，请确认文件存在且配置完整。
- 若 build_runner 有冲突，请使用 --clean-build 或手动清理生成目录后再试。
