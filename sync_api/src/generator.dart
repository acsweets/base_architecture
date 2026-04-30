import 'dart:io';

import 'package:path/path.dart' as p;

import './command_runner.dart';
import './dart_writer.dart';
import './logger.dart';
import './schema.dart';
import './utils.dart';

/// API 文件描述信息。
/// 路径参数描述信息。
class PathParamSpec {
  const PathParamSpec({
    required this.name,
    required this.placeholder,
    required this.dartType,
    this.description,
  });

  /// Dart 参数名（camelCase），如 `id`、`dayId`、`commentId`
  final String name;

  /// 原始占位符（含花括号），如 `{id}`、`{dayId}`
  final String placeholder;

  /// Dart 类型，路径参数通常为 `int` 或 `String`
  final String dartType;

  /// 参数描述
  final String? description;
}

class ApiFileSpec {
  const ApiFileSpec({
    required this.path,
    required this.httpMethod,
    required this.filePath,
    required this.fileBase,
    required this.apiDir,
    required this.apiMethodName,
    required this.apiVariableName,
    required this.requestClassName,
    required this.responseClassName,
    required this.responseFromJson,
    required this.responseTypeName,
    required this.requestFields,
    required this.responseFields,
    required this.pathParams,
    required this.isPublic,
    required this.summary,
    required this.description,
    required this.deprecated,
    required this.importSchemas,
    required this.modelsDir,
    this.isListResult = false,
  });

  final String path;

  /// HTTP 方法：'post', 'get', 'put', 'delete'。
  final String httpMethod;
  final String filePath;
  final String fileBase;
  final String apiDir;
  final String apiMethodName;
  final String apiVariableName;
  final String requestClassName;
  final String? responseClassName;
  final String responseFromJson;
  final String responseTypeName;
  final List<FieldSpec> requestFields;
  final List<FieldSpec> responseFields;
  final List<PathParamSpec> pathParams;
  final bool isPublic;
  final String? summary;
  final String? description;
  final bool deprecated;
  final Set<String> importSchemas;
  final String modelsDir;

  /// 是否返回 ListResult（用于 GET 列表接口）。
  final bool isListResult;
}

/// OpenAPI 代码生成器。
class OpenApiGenerator {
  const OpenApiGenerator({
    required this.rootDir,
    required this.openApi,
    required this.filter,
    required this.cleanBuild,
  });

  final String rootDir;
  final Map<String, dynamic> openApi;
  final String? filter;
  final bool cleanBuild;

  /// 生成 API 文件、模型文件，并执行格式化和 build_runner。
  Future<void> generate() async {
    final serviceName = _getServiceName();
    final serviceRoot = p.join(rootDir, 'lib', 'rpc', serviceName);
    final modelsDir = p.join(serviceRoot, 'models');

    if (cleanBuild) {
      final dir = Directory(serviceRoot);
      if (dir.existsSync()) {
        dir.deleteSync(recursive: true);
      }
    }

    Directory(modelsDir).createSync(recursive: true);

    final components = _componentsSchemas();
    final schemaRegistry = SchemaRegistry(components);

    final apiFiles = <ApiFileSpec>[];
    final allApiFiles = <ApiFileSpec>[];

    // 先收集每个 path 有哪些 HTTP 方法，用于判断是否需要在命名中区分 method。
    final pathMethods = <String, Set<String>>{};
    final paths = (openApi['paths'] as Map?)?.cast<String, dynamic>() ?? {};
    for (final entry in paths.entries) {
      final pathItem = entry.value;
      if (pathItem is! Map) continue;
      final methods = <String>{};
      for (final m in ['post', 'get', 'put', 'delete']) {
        if (pathItem[m] is Map) methods.add(m);
      }
      pathMethods[entry.key] = methods;
    }

    // 解析 paths，并按 filter 过滤。
    for (final entry in paths.entries) {
      final path = entry.key;
      final matchesFilter =
          filter == null || filter!.isEmpty || path.startsWith(filter!);

      final pathItem = entry.value;
      if (pathItem is! Map) {
        continue;
      }

      // 遍历所有支持的 HTTP 方法。
      for (final httpMethod in ['post', 'get', 'put', 'delete']) {
        final operation = pathItem[httpMethod];
        if (operation is! Map) {
          continue;
        }

        // 跳过仅服务端的接口。
        if (operation['x-server-only'] == 'true') {
          continue;
        }

        final apiSpec = _buildApiSpec(
          path: path,
          httpMethod: httpMethod,
          operation: operation.cast<String, dynamic>(),
          pathParameters: _extractPathParameters(pathItem),
          pathParams: _extractPathParamSpecs(operation.cast<String, dynamic>()),
          serviceName: serviceName,
          schemaRegistry: schemaRegistry,
        );

        if (apiSpec == null) {
          continue;
        }

        allApiFiles.add(apiSpec);
        if (matchesFilter) {
          apiFiles.add(apiSpec);
        }
      }
    }

    final apiProgress = logger.progress('Generating API files');
    for (final api in apiFiles) {
      _writeApiFile(api, modelsDir: modelsDir);
    }
    apiProgress.complete('Generated API files');

    final facadeProgress = logger.progress('Generating service facade');
    _writeServiceFacade(
      serviceName: serviceName,
      serviceRoot: serviceRoot,
      modelsDir: modelsDir,
      apiFiles: allApiFiles,
    );
    facadeProgress.complete('Generated service facade');

    final usedSchemas = <String>{};
    for (final api in apiFiles) {
      usedSchemas.addAll(api.importSchemas);
    }

    final pending = List<String>.from(usedSchemas);
    final visited = <String>{};
    while (pending.isNotEmpty) {
      final schemaName = pending.removeLast();
      if (!visited.add(schemaName)) {
        continue;
      }
      final schema = schemaRegistry.getSchema(schemaName);
      if (schema == null) {
        continue;
      }

      final unionSpec = schemaRegistry.buildUnionSpec(schemaName);
      if (unionSpec != null) {
        for (final variant in unionSpec.variants) {
          for (final field in variant.fields) {
            for (final referenced in field.referencedSchemas) {
              if (usedSchemas.add(referenced)) {
                pending.add(referenced);
              }
            }
          }
        }
      } else {
        final fields = schemaRegistry.buildFieldsForClass(
          schema,
          expandRefInProperties: true,
        );
        for (final field in fields) {
          for (final referenced in field.referencedSchemas) {
            if (usedSchemas.add(referenced)) {
              pending.add(referenced);
            }
          }
        }
      }
    }

    final modelProgress = logger.progress('Generating model files');
    final componentGenerator = ComponentGenerator(
      schemaRegistry: schemaRegistry,
      usedSchemas: usedSchemas,
      modelsDir: modelsDir,
    );
    componentGenerator.generate();
    modelProgress.complete('Generated model files');

    final collectorProgress = logger.progress('Generating service collector');
    _writeServiceCollector(
      serviceName: serviceName,
      serviceRoot: serviceRoot,
      modelsDir: modelsDir,
      apiFiles: allApiFiles,
      schemaRegistry: schemaRegistry,
      usedSchemas: usedSchemas,
    );
    collectorProgress.complete('Generated service collector');

    const formatTitle = 'Formatting generated code';
    final formatProgress = logger.progress('$formatTitle...');
    await runCommand(
      ['dart', 'format', serviceRoot],
      workingDirectory: rootDir,
      rootDir: rootDir,
      commandTitle: formatTitle,
    );
    formatProgress.complete('Formatted generated code');

    const buildTitle = 'Running build_runner';
    final buildProgress = logger.progress('$buildTitle...');
    await runCommand(
      ['dart', 'run', 'build_runner', 'build', '--delete-conflicting-outputs'],
      workingDirectory: rootDir,
      rootDir: rootDir,
      commandTitle: buildTitle,
    );
    buildProgress.complete('build_runner finished');
  }

  /// 从 OpenAPI 的 tags 中读取服务名。
  String _getServiceName() {
    final tags = openApi['tags'];
    if (tags is List && tags.isNotEmpty) {
      final first = tags.first;
      if (first is Map && first['name'] is String) {
        return first['name'] as String;
      }
    }

    return 'auklet';
  }

  /// 获取 components.schemas。
  Map<String, dynamic> _componentsSchemas() {
    final components = openApi['components'];
    if (components is Map) {
      final schemas = components['schemas'];
      if (schemas is Map) {
        return schemas.cast<String, dynamic>();
      }
    }
    return {};
  }

  /// 构建单个 API 文件描述。
  ApiFileSpec? _buildApiSpec({
    required String path,
    required String httpMethod,
    required Map<String, dynamic> operation,
    required List<Map<String, dynamic>> pathParameters,
    required List<PathParamSpec> pathParams,
    required String serviceName,
    required SchemaRegistry schemaRegistry,
  }) {
    final tagPath = _firstTagPath(operation) ?? serviceName;
    final apiDir = _buildApiDir(serviceName: serviceName, tagPath: tagPath);
    // 为不同 HTTP 方法生成不同的文件名，避免同一路径多方法冲突。
    final methodSuffix = httpMethod == 'post' ? '' : '_$httpMethod';
    final fileBase = '${pathToFileBase(path)}$methodSuffix';
    final filePath = p.join(apiDir, '$fileBase.api.dart');

    // 对于有 requestBody 的方法（POST/PUT），从 body 提取 schema。
    final hasBody = httpMethod == 'post' || httpMethod == 'put';
    final requestSchema = hasBody ? _extractRequestSchema(operation) : null;
    final responseSchema = _extractResponseDataSchema(operation);

    // 合并 pathItem 级别和 operation 级别的 parameters。
    final operationParams = _extractOperationParameters(operation);
    final allParams = [...pathParameters, ...operationParams];

    // 构建请求字段。
    final List<FieldSpec> requestFields;
    if (requestSchema != null) {
      requestFields = schemaRegistry.buildFieldsForClass(
        requestSchema,
        expandRefInProperties: false,
      );
    } else if (!hasBody && allParams.isNotEmpty) {
      requestFields = _buildFieldsFromParameters(allParams, schemaRegistry);
    } else {
      requestFields = <FieldSpec>[];
    }

    final baseName = pathToPascal(path);
    final methodPascal = httpMethod == 'post' ? '' : capitalize(httpMethod);
    final requestClassName = '$baseName${methodPascal}Request';

    // 检测是否为列表接口。
    final isListResult = _isListResponseSchema(responseSchema);

    // 当 data 直接是 $ref 时，不再生成 Response 类，直接用引用模型的 fromJson。
    // 当 data 是 array 且 items 是 $ref 时（列表接口），也直接用引用模型的 fromJson。
    final responseRefName = _schemaRefName(responseSchema, schemaRegistry);
    final arrayItemRefName = isListResult && responseRefName == null
        ? _arrayItemRefName(responseSchema, schemaRegistry)
        : null;
    final effectiveRefName = responseRefName ?? arrayItemRefName;

    final responseClassName = responseSchema == null || effectiveRefName != null
        ? null
        : '$baseName${methodPascal}Response';
    final responseFromJson = effectiveRefName != null
        ? '${toPascalCase(effectiveRefName)}.fromJson'
        : responseSchema == null
        ? '(json) => json'
        : '$baseName${methodPascal}Response.fromJson';
    final responseTypeName = effectiveRefName != null
        ? toPascalCase(effectiveRefName)
        : responseClassName ?? 'Object';

    final responseFields = responseSchema == null || effectiveRefName != null
        ? <FieldSpec>[]
        : schemaRegistry.buildFieldsForClass(
            responseSchema,
            expandRefInProperties: false,
          );

    final importRefs = <String>{};
    for (final field in [...requestFields, ...responseFields]) {
      importRefs.addAll(field.referencedSchemas);
    }
    if (responseRefName != null) {
      importRefs.add(responseRefName);
    }
    if (arrayItemRefName != null) {
      importRefs.add(arrayItemRefName);
    }

    final apiMethodName = pathToCamel(path) + methodPascal;

    return ApiFileSpec(
      path: path,
      httpMethod: httpMethod,
      filePath: filePath,
      fileBase: '$fileBase.api',
      apiDir: apiDir,
      apiMethodName: apiMethodName,
      apiVariableName: '\$$apiMethodName',
      requestClassName: requestClassName,
      responseClassName: responseClassName,
      responseFromJson: responseFromJson,
      responseTypeName: responseTypeName,
      requestFields: requestFields,
      responseFields: responseFields,
      pathParams: pathParams,
      isPublic: _isPublicApi(operation['security']),
      summary: operation['summary']?.toString(),
      description: operation['description']?.toString(),
      deprecated: operation['deprecated'] == true,
      importSchemas: importRefs,
      modelsDir: p.join(rootDir, 'lib', 'rpc', serviceName, 'models'),
      isListResult: isListResult,
    );
  }

  String _buildApiDir({required String serviceName, required String tagPath}) {
    final segments = tagPath.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isNotEmpty && segments.first == serviceName) {
      segments.removeAt(0);
    }
    return p.joinAll([rootDir, 'lib', 'rpc', serviceName, 'apis', ...segments]);
  }

  /// 从 pathItem 级别提取公共 parameters（路径参数等）。
  List<Map<String, dynamic>> _extractPathParameters(Map pathItem) {
    final params = pathItem['parameters'];
    if (params is! List) return [];
    return params
        .whereType<Map>()
        .map((p) => p.cast<String, dynamic>())
        .toList();
  }

  /// 从 operation 级别提取 parameters。
  List<Map<String, dynamic>> _extractOperationParameters(
    Map<String, dynamic> operation,
  ) {
    final params = operation['parameters'];
    if (params is! List) return [];
    return params
        .whereType<Map>()
        .map((p) => p.cast<String, dynamic>())
        .toList();
  }

  /// 从 OpenAPI parameters 数组构建请求字段列表。
  List<FieldSpec> _buildFieldsFromParameters(
    List<Map<String, dynamic>> parameters,
    SchemaRegistry schemaRegistry,
  ) {
    final fields = <FieldSpec>[];
    final seenNames = <String>{};

    for (final param in parameters) {
      final name = param['name']?.toString();
      if (name == null || name.isEmpty) continue;

      final inValue = param['in']?.toString() ?? '';
      if (inValue != 'query' && inValue != 'path') continue;

      if (!seenNames.add(name)) continue;

      final schema = param['schema'];
      final isRequired = param['required'] == true;
      final description = param['description']?.toString();

      String dartType = 'String';
      String? defaultValueLiteral;

      if (schema is Map) {
        final mapSchema = schema.cast<String, dynamic>();
        final type = normalizeType(mapSchema['type']);
        switch (type) {
          case 'integer':
            dartType = 'int';
            break;
          case 'number':
            dartType = 'double';
            break;
          case 'boolean':
            dartType = 'bool';
            break;
          default:
            dartType = 'String';
        }

        final defaultValue = mapSchema['default'];
        if (defaultValue != null) {
          if (defaultValue is String) {
            defaultValueLiteral = "'$defaultValue'";
          } else {
            defaultValueLiteral = defaultValue.toString();
          }
        }
      }

      final camelName = toCamelCase(name);
      final jsonKey = camelName != name ? name : camelName;

      fields.add(
        FieldSpec(
          name: camelName,
          jsonKey: jsonKey,
          dartType: dartType,
          isRequired: isRequired,
          isNullable: !isRequired,
          description: description,
          defaultValueLiteral: defaultValueLiteral,
          referencedSchemas: const {},
          isEnum: false,
        ),
      );
    }

    return fields;
  }

  /// 检测响应 data schema 是否为列表类型。
  bool _isListResponseSchema(Map<String, dynamic>? schema) {
    if (schema == null) return false;
    final type = schema['type'];
    if (type == 'array') return true;
    final properties = schema['properties'];
    if (properties is Map) {
      if (properties.containsKey('list') ||
          properties.containsKey('items') ||
          properties.containsKey('records')) {
        return true;
      }
    }
    return false;
  }

  bool _isPublicApi(Object? security) {
    if (security is List) {
      return security.isEmpty;
    }
    return false;
  }

  String? _firstTagPath(Map<String, dynamic> post) {
    final tags = post['tags'];
    if (tags is List && tags.isNotEmpty) {
      final tag = tags.first;
      if (tag is String && tag.isNotEmpty) {
        return tag;
      }
    }
    return null;
  }

  Map<String, dynamic>? _extractRequestSchema(Map<String, dynamic> post) {
    final requestBody = post['requestBody'];
    if (requestBody is! Map) {
      return null;
    }

    final content = requestBody['content'];
    if (content is Map) {
      if (content['application/json'] is Map) {
        final jsonContent = content['application/json'] as Map;
        if (jsonContent['schema'] is Map) {
          return (jsonContent['schema'] as Map).cast<String, dynamic>();
        }
      }

      for (final entry in content.entries) {
        if (entry.value is Map && (entry.value as Map)['schema'] is Map) {
          return ((entry.value as Map)['schema'] as Map)
              .cast<String, dynamic>();
        }
      }
    }

    return null;
  }

  /// 从 OpenAPI 操作的 parameters 中提取路径参数（in == 'path'）并构建 [PathParamSpec] 列表。
  List<PathParamSpec> _extractPathParamSpecs(Map<String, dynamic> operation) {
    final parameters = operation['parameters'];
    if (parameters is! List) {
      return <PathParamSpec>[];
    }

    final params = <PathParamSpec>[];
    for (final param in parameters) {
      if (param is! Map) continue;
      if (param['in'] != 'path') continue;

      final name = param['name']?.toString();
      if (name == null || name.isEmpty) continue;

      final schema = param['schema'];
      final schemaMap = schema is Map
          ? schema.cast<String, dynamic>()
          : <String, dynamic>{'type': 'string'};

      // 根据 schema type 推断 Dart 类型
      final schemaType = schemaMap['type']?.toString() ?? 'string';
      final dartType = switch (schemaType) {
        'integer' => 'int',
        'number' => 'double',
        _ => 'String',
      };

      final dartName = toCamelCase(name);
      final description = param['description']?.toString();

      params.add(
        PathParamSpec(
          name: dartName,
          placeholder: '{$name}',
          dartType: dartType,
          description: description,
        ),
      );
    }

    return params;
  }

  Map<String, dynamic>? _extractResponseDataSchema(Map<String, dynamic> post) {
    final responses = post['responses'];
    if (responses is! Map) {
      return null;
    }

    final resp200 = responses['200'];
    if (resp200 is! Map) {
      return null;
    }

    final content = resp200['content'];
    if (content is! Map) {
      return null;
    }

    Map? jsonContent;
    if (content['application/json'] is Map) {
      jsonContent = content['application/json'] as Map;
    } else {
      for (final entry in content.entries) {
        if (entry.value is Map) {
          jsonContent = entry.value as Map;
          break;
        }
      }
    }

    if (jsonContent == null) {
      return null;
    }

    final schema = jsonContent['schema'];
    if (schema is! Map) {
      return null;
    }

    // 直接在 properties 中查找 data
    final properties = schema['properties'];
    if (properties is Map && properties['data'] is Map) {
      return (properties['data'] as Map).cast<String, dynamic>();
    }

    // 处理 allOf 结构：遍历子 schema 查找包含 data 属性的那个
    final allOf = schema['allOf'];
    if (allOf is List) {
      for (final item in allOf) {
        if (item is Map) {
          final itemProps = item['properties'];
          if (itemProps is Map && itemProps['data'] is Map) {
            return (itemProps['data'] as Map).cast<String, dynamic>();
          }
        }
      }
    }

    // 处理 oneOf / anyOf 结构
    for (final key in ['oneOf', 'anyOf']) {
      final union = schema[key];
      if (union is List) {
        for (final item in union) {
          if (item is Map) {
            final itemProps = item['properties'];
            if (itemProps is Map && itemProps['data'] is Map) {
              return (itemProps['data'] as Map).cast<String, dynamic>();
            }
          }
        }
      }
    }

    return null;
  }

  String? _schemaRefName(
    Map<String, dynamic>? schema,
    SchemaRegistry schemaRegistry,
  ) {
    final ref = schema?['\$ref'];
    if (ref is String) {
      final rawName = refToName(ref);
      if (rawName == null) {
        return null;
      }
      return schemaRegistry.preferredAliasName(rawName) ?? rawName;
    }
    return null;
  }

  /// 从 array schema 的 items 中提取 $ref 引用名。
  /// 用于列表接口：当 data 是 `{"type": "array", "items": {"$ref": "..."}}`
  /// 时，直接使用 items 引用的模型作为列表元素类型。
  String? _arrayItemRefName(
    Map<String, dynamic>? schema,
    SchemaRegistry schemaRegistry,
  ) {
    if (schema == null) return null;
    final type = schema['type'];
    if (type != 'array') return null;
    final items = schema['items'];
    if (items is! Map) return null;
    return _schemaRefName(items.cast<String, dynamic>(), schemaRegistry);
  }

  String _normalizeRelativeImport(String relativePath) {
    if (relativePath.startsWith('.')) {
      return relativePath;
    }
    return './$relativePath';
  }

  void _writeApiFile(ApiFileSpec api, {required String modelsDir}) {
    final buffer = StringBuffer();
    buffer.writeln(
      "import 'package:freezed_annotation/freezed_annotation.dart';",
    );
    buffer.writeln('');

    // 导入项目的 HttpClient 和 Result
    final httpClientPath = p.join(rootDir, 'lib', 'http', 'http_client.dart');
    final resultPath = p.join(rootDir, 'lib', 'http', 'result.dart');
    buffer.writeln(
      "import '${_normalizeRelativeImport(p.relative(httpClientPath, from: api.apiDir))}';",
    );
    buffer.writeln(
      "import '${_normalizeRelativeImport(p.relative(resultPath, from: api.apiDir))}';",
    );

    final imports = resolveImports(
      api.apiDir,
      api.importSchemas,
      modelsDir,
      suffix: '.model.dart',
    );
    for (final importPath in imports) {
      buffer.writeln("import '${_normalizeRelativeImport(importPath)}';");
    }

    buffer.writeln('');
    buffer.writeln("part '${api.fileBase}.freezed.dart';");
    buffer.writeln("part '${api.fileBase}.g.dart';");
    buffer.writeln('');

    _writeApiFunction(buffer, api);

    writeFreezedClassTopLevel(
      buffer: buffer,
      className: api.requestClassName,
      fields: api.requestFields,
    );

    if (api.responseClassName != null) {
      writeFreezedClassTopLevel(
        buffer: buffer,
        className: api.responseClassName!,
        fields: api.responseFields,
      );
    }

    Directory(api.apiDir).createSync(recursive: true);
    File(api.filePath).writeAsStringSync(buffer.toString());
  }

  /// 生成 API 调用函数，使用项目的 HttpClient。
  void _writeApiFunction(StringBuffer buffer, ApiFileSpec api) {
    final summary = api.summary?.trim() ?? '';
    final description = api.description?.trim() ?? '';

    if (summary.isNotEmpty) {
      buffer.writeln('/// $summary');
    }
    if (description.isNotEmpty) {
      for (final line in description.split('\n')) {
        if (line.trim().isEmpty) {
          continue;
        }
        buffer.writeln('/// ${line.trim()}');
      }
    }

    if (api.deprecated) {
      buffer.writeln("@Deprecated('接口已经废弃，请勿使用')");
    }

    final requestType = api.requestClassName;
    final path = api.path;
    final functionName = api.apiVariableName;
    final pathParams = api.pathParams;

    // 返回类型：列表接口用 ListResult<T>，单对象接口用 Result<T>
    final hasResponseModel = api.responseTypeName != 'Object';
    final String resultType;
    if (api.isListResult && hasResponseModel) {
      resultType = 'ListResult<${api.responseTypeName}>';
    } else if (hasResponseModel) {
      resultType = 'Result<${api.responseTypeName}>';
    } else {
      resultType = 'Result';
    }

    // 根据 HTTP 方法和是否列表接口选择 HttpClient 方法。
    final httpMethod = api.httpMethod;
    final String clientMethod;
    if (api.isListResult) {
      // 列表接口使用 ListResult 系列方法
      switch (httpMethod) {
        case 'get':
          clientMethod = 'getListResult';
          break;
        default:
          clientMethod = 'postListResult';
      }
    } else {
      switch (httpMethod) {
        case 'get':
          clientMethod = 'getResult';
          break;
        case 'put':
          clientMethod = 'putResult';
          break;
        case 'delete':
          clientMethod = 'deleteResult';
          break;
        default:
          clientMethod = 'postResult';
      }
    }

    // GET/DELETE 使用 queryParameters，POST/PUT 使用 data。
    final usesQueryParams = httpMethod == 'get' || httpMethod == 'delete';

    // 构建函数签名：request + 路径参数
    if (pathParams.isEmpty) {
      buffer.writeln(
        'Future<$resultType> $functionName($requestType request) async {',
      );
    } else {
      final pathParamDecls = pathParams
          .map((p) => 'required ${p.dartType} ${p.name}')
          .join(', ');
      buffer.writeln(
        'Future<$resultType> $functionName($requestType request, {$pathParamDecls}) async {',
      );
    }

    // 构建 URL：将路径占位符替换为实际参数值
    if (pathParams.isNotEmpty) {
      buffer.write("  final url = '$path'");
      for (final param in pathParams) {
        buffer.write(
          ".replaceAll('${param.placeholder}', '\${${param.name}}')",
        );
      }
      buffer.writeln(';');
      buffer.writeln("  return HttpClient.instance.$clientMethod(");
      buffer.writeln("    url,");
    } else {
      buffer.writeln("  return HttpClient.instance.$clientMethod(");
      buffer.writeln("    '$path',");
    }

    if (usesQueryParams) {
      // GET/DELETE：将请求参数作为 queryParameters 传递。
      if (api.requestFields.isNotEmpty) {
        buffer.writeln(
          '    queryParameters: request.toJson()..removeWhere((_, v) => v == null),',
        );
      }
    } else {
      // POST/PUT：将请求参数作为 data 传递。
      buffer.writeln('    data: request.toJson(),');
    }
    if (hasResponseModel) {
      buffer.writeln('    fromJsonT: ${api.responseFromJson},');
    }
    buffer.writeln('  );');
    buffer.writeln('}');
    buffer.writeln('');
  }

  void _writeServiceFacade({
    required String serviceName,
    required String serviceRoot,
    required String modelsDir,
    required List<ApiFileSpec> apiFiles,
  }) {
    final className = toPascalCase(serviceName);
    final filePath = p.join(serviceRoot, '$serviceName.dart');

    final buffer = StringBuffer();
    buffer.writeln('//==============================================//');
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND       //');
    buffer.writeln('//                                              //');
    buffer.writeln('// Command: dart run scripts/sync_api/main.dart //');
    buffer.writeln('//==============================================//');
    buffer.writeln('');

    // 导入项目的 Result
    final resultPath = p.join(rootDir, 'lib', 'http', 'result.dart');
    final resultImport = _normalizeRelativeImport(
      p.relative(resultPath, from: serviceRoot),
    );
    buffer.writeln("import '$resultImport';");

    final apiImports = <String>{};
    final modelImports = <String>{};

    for (final api in apiFiles) {
      if (!File(api.filePath).existsSync()) {
        continue;
      }
      final relativeApi = _normalizeRelativeImport(
        p.relative(api.filePath, from: serviceRoot),
      );
      apiImports.add(relativeApi);

      if (api.responseClassName == null && api.responseTypeName != 'Object') {
        final modelName = api.responseTypeName;
        final modelFileName = '${toSnakeCase(modelName)}.model.dart';
        final modelPath = p.join(modelsDir, modelFileName);
        modelImports.add(
          _normalizeRelativeImport(p.relative(modelPath, from: serviceRoot)),
        );
      }

      for (final field in api.requestFields) {
        for (final schemaName in field.referencedSchemas) {
          final modelFileName = '${toSnakeCase(schemaName)}.model.dart';
          final modelPath = p.join(modelsDir, modelFileName);
          modelImports.add(
            _normalizeRelativeImport(p.relative(modelPath, from: serviceRoot)),
          );
        }
      }
    }

    final sortedApiImports = apiImports.toList()..sort();
    for (final importPath in sortedApiImports) {
      buffer.writeln("import '$importPath';");
    }

    final sortedModelImports = modelImports.toList()..sort();
    for (final importPath in sortedModelImports) {
      buffer.writeln("import '$importPath';");
    }

    buffer.writeln('');
    buffer.writeln('/// $serviceName 服务接口汇总。');
    buffer.writeln('///');
    buffer.writeln('/// 使用示例：');
    buffer.writeln('/// ```dart');
    buffer.writeln(
      '/// final result = await $className.instance.apiPassportUserMe();',
    );
    buffer.writeln('/// if (result.isSuccess) {');
    buffer.writeln('///   // 处理 result.data');
    buffer.writeln('/// }');
    buffer.writeln('/// ```');
    buffer.writeln('class $className {');
    buffer.writeln('  const $className._();');
    buffer.writeln('  static const instance = $className._();');
    buffer.writeln('');

    final sortedApis = apiFiles.toList()
      ..sort((a, b) => a.apiMethodName.compareTo(b.apiMethodName));

    for (final api in sortedApis) {
      if (!File(api.filePath).existsSync()) {
        continue;
      }
      _writeServiceFacadeMethod(buffer, api);
    }

    buffer.writeln('}');

    File(filePath).writeAsStringSync(buffer.toString());
  }

  void _writeServiceFacadeMethod(StringBuffer buffer, ApiFileSpec api) {
    final summary = api.summary?.trim() ?? '';
    final description = api.description?.trim() ?? '';

    if (summary.isNotEmpty) {
      buffer.writeln('  /// $summary');
    }

    if (description.isNotEmpty) {
      for (final line in description.split('\n')) {
        if (line.trim().isEmpty) {
          continue;
        }
        buffer.writeln('  /// ${line.trim()}');
      }
    }

    if (summary.isNotEmpty || description.isNotEmpty) {
      buffer.writeln('  ///');
    }

    buffer.writeln('  /// 服务端接口路径：`${api.path}`');

    final describedFields = api.requestFields
        .where(
          (field) =>
              field.description != null && field.description!.trim().isNotEmpty,
        )
        .toList();

    if (describedFields.isNotEmpty) {
      buffer.writeln('  ///');
      buffer.writeln('  /// 参数说明：');
      for (final field in describedFields) {
        final desc = field.description!.trim().replaceAll('\n', ' ');
        buffer.writeln('  /// - [${field.name}]：$desc');
      }
    }

    if (api.deprecated) {
      buffer.writeln("  @Deprecated('接口已经废弃，请勿使用')");
    }

    final hasResponseModel = api.responseTypeName != 'Object';
    final String resultType;
    if (api.isListResult && hasResponseModel) {
      resultType = 'ListResult<${api.responseTypeName}>';
    } else if (hasResponseModel) {
      resultType = 'Result<${api.responseTypeName}>';
    } else {
      resultType = 'Result';
    }

    final pathParams = api.pathParams;
    final hasPathParams = pathParams.isNotEmpty;

    // 无请求字段且无路径参数：零参数方法
    if (api.requestFields.isEmpty && !hasPathParams) {
      buffer.writeln('  Future<$resultType> ${api.apiMethodName}() =>');
      buffer.writeln(
        '      ${api.apiVariableName}(${api.requestClassName}());',
      );
      buffer.writeln('');
      return;
    }

    // 构建方法签名
    buffer.writeln('  Future<$resultType> ${api.apiMethodName}({');

    // 路径参数放在最前面，始终 required
    final pathParamNames = pathParams.map((p) => p.name).toSet();
    for (final param in pathParams) {
      buffer.writeln('    required ${param.dartType} ${param.name},');
    }

    // 请求字段（排除与路径参数同名的字段，避免重复定义）
    final filteredFields = api.requestFields
        .where((f) => !pathParamNames.contains(f.name))
        .toList();

    for (final field in filteredFields) {
      final type = field.dartType + (field.isNullable ? '?' : '');
      final requiredKeyword =
          field.isRequired && field.defaultValueLiteral == null
          ? 'required '
          : '';
      final defaultValue = field.defaultValueLiteral == null
          ? ''
          : ' = ${field.defaultValueLiteral}';
      buffer.writeln('    $requiredKeyword$type ${field.name}$defaultValue,');
    }

    buffer.writeln('  }) => ${api.apiVariableName}(');
    buffer.writeln('    ${api.requestClassName}(');
    for (final field in api.requestFields) {
      buffer.writeln('      ${field.name}: ${field.name},');
    }
    buffer.writeln('    ),');

    // 传递路径参数
    for (final param in pathParams) {
      buffer.writeln('    ${param.name}: ${param.name},');
    }

    buffer.writeln('  );');
    buffer.writeln('');
  }

  void _writeServiceCollector({
    required String serviceName,
    required String serviceRoot,
    required String modelsDir,
    required List<ApiFileSpec> apiFiles,
    required SchemaRegistry schemaRegistry,
    required Set<String> usedSchemas,
  }) {
    final className = toPascalCase(serviceName);
    final collectSingleMethodName = 'collect${className}Model';
    final collectMethodName = 'collect${className}Models';
    final filePath = p.join(serviceRoot, '${serviceName}_collector.dart');

    final modelSchemaNames =
        usedSchemas
            .where((name) => schemaRegistry.buildEnumSpec(name) == null)
            .toList()
          ..sort();

    final collectorSpecs = <String, CollectorClassSpec>{};
    final modelClassNames = <String>{};

    for (final schemaName in modelSchemaNames) {
      final schema = schemaRegistry.getSchema(schemaName);
      if (schema == null) {
        continue;
      }

      final unionSpec = schemaRegistry.buildUnionSpec(schemaName);
      final fields = unionSpec == null
          ? schemaRegistry.buildFieldsForClass(
              schema,
              expandRefInProperties: true,
            )
          : <FieldSpec>[];

      final modelClassName = unionSpec?.className ?? toPascalCase(schemaName);
      modelClassNames.add(modelClassName);
      collectorSpecs.putIfAbsent(
        modelClassName,
        () => CollectorClassSpec(
          className: modelClassName,
          fields: fields,
          unionSpec: unionSpec,
        ),
      );

      if (unionSpec != null) {
        for (final variant in unionSpec.variants) {
          modelClassNames.add(variant.className);
          collectorSpecs.putIfAbsent(
            variant.className,
            () => CollectorClassSpec(
              className: variant.className,
              fields: variant.fields,
              unionBaseName: unionSpec.className,
            ),
          );
        }
      }
    }

    for (final api in apiFiles) {
      if (!File(api.filePath).existsSync()) {
        continue;
      }
      final responseClassName = api.responseClassName;
      if (responseClassName == null) {
        continue;
      }
      collectorSpecs.putIfAbsent(
        responseClassName,
        () => CollectorClassSpec(
          className: responseClassName,
          fields: api.responseFields,
        ),
      );
    }

    final buffer = StringBuffer();
    buffer.writeln('//==============================================//');
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND       //');
    buffer.writeln('//                                              //');
    buffer.writeln('// Command: dart run scripts/sync_api/main.dart //');
    buffer.writeln('//==============================================//');
    buffer.writeln('');

    final importPaths = <String>{};
    final modelImports = resolveImports(
      serviceRoot,
      modelSchemaNames.toSet(),
      modelsDir,
      suffix: '.model.dart',
    );
    importPaths.addAll(
      modelImports.map((path) => _normalizeRelativeImport(path)),
    );

    for (final api in apiFiles) {
      if (!File(api.filePath).existsSync()) {
        continue;
      }
      if (api.responseClassName == null) {
        continue;
      }
      importPaths.add(
        _normalizeRelativeImport(p.relative(api.filePath, from: serviceRoot)),
      );
    }

    final sortedImports = importPaths.toList()..sort();
    for (final importPath in sortedImports) {
      buffer.writeln("import '$importPath';");
    }

    final sortedSpecs = collectorSpecs.values.toList()
      ..sort((a, b) => a.className.compareTo(b.className));
    final switchSpecs = _buildCollectorDispatchSpecs(
      collectorSpecs: collectorSpecs,
      schemaRegistry: schemaRegistry,
      usedSchemas: usedSchemas,
    );

    buffer.writeln('');
    buffer.writeln('/// 从任意对象中采集当前服务定义的模型。');
    buffer.writeln('///');
    buffer.writeln('/// 传入单个任意模型实例或响应对象 [model]。');
    buffer.writeln('/// 方法会递归遍历引用到的模型并产出结果，不做去重。');
    buffer.writeln(
      'Iterable<Object> $collectSingleMethodName(Object model) sync* {',
    );
    buffer.writeln('  switch (model) {');
    for (final spec in switchSpecs) {
      buffer.writeln('    case final ${spec.className} m:');
      buffer.writeln('      yield* _collect${spec.className}(m);');
      buffer.writeln();
    }
    buffer.writeln('    case _:');
    buffer.writeln('      return;');
    buffer.writeln('  }');
    buffer.writeln('}');

    buffer.writeln('');
    buffer.writeln('/// 从任意对象中采集当前服务定义的模型。');
    buffer.writeln('///');
    buffer.writeln('/// 传入任意模型实例或响应对象组成的 [models]。');
    buffer.writeln('/// 方法会递归遍历引用到的模型并产出结果，不做去重。');
    buffer.writeln(
      'Iterable<Object> $collectMethodName(Iterable<Object> models) sync* {',
    );
    buffer.writeln('  for (final model in models) {');
    buffer.writeln('    yield* $collectSingleMethodName(model);');
    buffer.writeln('  }');
    buffer.writeln('}');
    buffer.writeln('');

    final collectableClassNames = modelClassNames.toSet();
    for (final spec in sortedSpecs) {
      _writeCollectorMethod(
        buffer: buffer,
        spec: spec,
        collectSingleMethodName: collectSingleMethodName,
        collectableClassNames: collectableClassNames,
      );
    }

    File(filePath).writeAsStringSync(buffer.toString());
  }

  List<CollectorClassSpec> _buildCollectorDispatchSpecs({
    required Map<String, CollectorClassSpec> collectorSpecs,
    required SchemaRegistry schemaRegistry,
    required Set<String> usedSchemas,
  }) {
    final classNames = collectorSpecs.keys.toList()..sort();
    final edges = <String, Set<String>>{};

    for (final className in classNames) {
      edges[className] = <String>{};
    }

    void addEdge({required String from, required String to}) {
      if (from == to) {
        return;
      }
      if (!edges.containsKey(from) || !edges.containsKey(to)) {
        return;
      }
      edges[from]!.add(to);
    }

    final sortedSchemas = usedSchemas.toList()..sort();
    for (final schemaName in sortedSchemas) {
      final inheritanceSpec = schemaRegistry.buildInheritanceSpec(schemaName);
      if (inheritanceSpec == null) {
        continue;
      }
      if (!usedSchemas.contains(inheritanceSpec.baseSchemaName)) {
        continue;
      }
      addEdge(
        from: toPascalCase(schemaName),
        to: inheritanceSpec.baseClassName,
      );
    }

    for (final className in classNames) {
      final unionBaseName = collectorSpecs[className]?.unionBaseName;
      if (unionBaseName == null || unionBaseName.isEmpty) {
        continue;
      }
      addEdge(from: className, to: unionBaseName);
    }

    final inDegree = <String, int>{};
    for (final className in classNames) {
      inDegree[className] = 0;
    }
    for (final targets in edges.values) {
      for (final target in targets) {
        inDegree[target] = (inDegree[target] ?? 0) + 1;
      }
    }

    final ready =
        inDegree.entries
            .where((entry) => entry.value == 0)
            .map((entry) => entry.key)
            .toList()
          ..sort();

    final orderedClassNames = <String>[];
    while (ready.isNotEmpty) {
      ready.sort();
      final className = ready.removeAt(0);
      orderedClassNames.add(className);

      final targets = edges[className]?.toList() ?? <String>[];
      targets.sort();
      for (final target in targets) {
        final nextInDegree = (inDegree[target] ?? 0) - 1;
        inDegree[target] = nextInDegree;
        if (nextInDegree == 0) {
          ready.add(target);
        }
      }
    }

    if (orderedClassNames.length != classNames.length) {
      final unresolved =
          classNames.where((name) => !orderedClassNames.contains(name)).toList()
            ..sort();
      throw StateError(
        'Collector model dispatch DAG contains cycle: ${unresolved.join(', ')}',
      );
    }

    return orderedClassNames
        .map((className) => collectorSpecs[className]!)
        .toList();
  }

  void _writeCollectorMethod({
    required StringBuffer buffer,
    required CollectorClassSpec spec,
    required String collectSingleMethodName,
    required Set<String> collectableClassNames,
  }) {
    buffer.writeln(
      'Iterable<Object> _collect${spec.className}(${spec.className} model) sync* {',
    );
    if (spec.unionSpec != null) {
      buffer.writeln('  if (model.runtimeType != ${spec.className}) {');
      buffer.writeln('    yield* $collectSingleMethodName(model);');
      buffer.writeln('  }');
      buffer.writeln('  return;');
      buffer.writeln('}');
      buffer.writeln('');
      return;
    }

    if (collectableClassNames.contains(spec.className)) {
      buffer.writeln('  yield model;');
    }

    _writeCollectorFields(
      buffer: buffer,
      fields: spec.fields,
      targetName: 'model',
      collectSingleMethodName: collectSingleMethodName,
      collectableClassNames: collectableClassNames,
    );

    buffer.writeln('}');
    buffer.writeln('');
  }

  void _writeCollectorFields({
    required StringBuffer buffer,
    required List<FieldSpec> fields,
    required String targetName,
    required String collectSingleMethodName,
    required Set<String> collectableClassNames,
  }) {
    for (final field in fields) {
      final collectableType = _parseCollectableType(
        field.dartType,
        collectableClassNames,
      );
      if (collectableType == null) {
        continue;
      }

      final valueName = '$targetName${toPascalCase(field.name)}Value';
      final isNullable = field.isNullable ? '?' : '';
      buffer.writeln(
        '    if ($targetName.${field.name} case final $valueName$isNullable) {',
      );
      _writeCollectableTraversal(
        buffer: buffer,
        type: collectableType,
        valueExpression: valueName,
        indent: '      ',
        baseName: valueName,
        collectSingleMethodName: collectSingleMethodName,
      );
      buffer.writeln('    }');
    }
  }

  CollectableTypeSpec? _parseCollectableType(
    String dartType,
    Set<String> collectableClassNames,
  ) {
    final trimmed = dartType.trim();
    final isNullable = trimmed.endsWith('?');
    final base = isNullable
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;

    if (base.startsWith('List<') && base.endsWith('>')) {
      final inner = _extractGeneric(base);
      final child = _parseCollectableType(inner, collectableClassNames);
      if (child == null) {
        return null;
      }
      return CollectableTypeSpec.list(child: child, isNullable: isNullable);
    }

    if (base.startsWith('Map<') && base.endsWith('>')) {
      final inner = _extractGeneric(base);
      final parts = _splitTopLevelGenerics(inner);
      if (parts.length != 2) {
        return null;
      }
      final valueType = parts[1].trim();
      final child = _parseCollectableType(valueType, collectableClassNames);
      if (child == null) {
        return null;
      }
      return CollectableTypeSpec.map(child: child, isNullable: isNullable);
    }

    if (collectableClassNames.contains(base)) {
      return CollectableTypeSpec.object(
        className: base,
        isNullable: isNullable,
      );
    }

    return null;
  }

  String _extractGeneric(String typeName) {
    final start = typeName.indexOf('<');
    final end = typeName.lastIndexOf('>');
    if (start == -1 || end == -1 || end <= start) {
      return '';
    }
    return typeName.substring(start + 1, end).trim();
  }

  List<String> _splitTopLevelGenerics(String input) {
    final parts = <String>[];
    final buffer = StringBuffer();
    var depth = 0;
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (char == '<') {
        depth++;
      } else if (char == '>') {
        depth--;
      } else if (char == ',' && depth == 0) {
        parts.add(buffer.toString().trim());
        buffer.clear();
        continue;
      }
      buffer.write(char);
    }
    final last = buffer.toString().trim();
    if (last.isNotEmpty) {
      parts.add(last);
    }
    return parts;
  }

  void _writeCollectableTraversal({
    required StringBuffer buffer,
    required CollectableTypeSpec type,
    required String valueExpression,
    required String indent,
    required String baseName,
    required String collectSingleMethodName,
  }) {
    switch (type.kind) {
      case CollectableTypeKind.object:
        final className = type.className;
        if (className == null) {
          buffer.writeln(
            '$indent yield* $collectSingleMethodName($valueExpression);',
          );
          return;
        }
        buffer.writeln('$indent yield* _collect$className($valueExpression);');
        return;
      case CollectableTypeKind.list:
        final itemName = '${baseName}Item';
        buffer.writeln('$indent for (final $itemName in $valueExpression) {');
        if (type.child!.isNullable) {
          buffer.writeln('$indent   if ($itemName == null) {');
          buffer.writeln('$indent     continue;');
          buffer.writeln('$indent   }');
        }
        _writeCollectableTraversal(
          buffer: buffer,
          type: type.child!,
          valueExpression: itemName,
          indent: '$indent   ',
          baseName: itemName,
          collectSingleMethodName: collectSingleMethodName,
        );
        buffer.writeln('$indent }');
        return;
      case CollectableTypeKind.map:
        final valueName = '${baseName}Value';
        buffer.writeln(
          '$indent for (final $valueName in $valueExpression.values) {',
        );
        if (type.child!.isNullable) {
          buffer.writeln('$indent   if ($valueName == null) {');
          buffer.writeln('$indent     continue;');
          buffer.writeln('$indent   }');
        }
        _writeCollectableTraversal(
          buffer: buffer,
          type: type.child!,
          valueExpression: valueName,
          indent: '$indent   ',
          baseName: valueName,
          collectSingleMethodName: collectSingleMethodName,
        );
        buffer.writeln('$indent }');
        return;
    }
  }
}

/// 组件模型生成器。
class ComponentGenerator {
  ComponentGenerator({
    required this.schemaRegistry,
    required this.usedSchemas,
    required this.modelsDir,
  });

  final SchemaRegistry schemaRegistry;
  final Set<String> usedSchemas;
  final String modelsDir;

  /// 生成所有被引用到的模型文件。
  void generate() {
    final sorted = usedSchemas.toList()..sort();
    for (final schemaName in sorted) {
      final schema = schemaRegistry.getSchema(schemaName);
      if (schema == null) {
        continue;
      }

      final className = toPascalCase(schemaName);
      final fileBase = '${toSnakeCase(schemaName)}.model';
      final filePath = p.join(
        modelsDir,
        '${toSnakeCase(schemaName)}.model.dart',
      );

      final enumSpec = schemaRegistry.buildEnumSpec(schemaName);
      if (enumSpec != null) {
        final buffer = StringBuffer();
        buffer.writeln(
          "import 'package:json_annotation/json_annotation.dart';",
        );
        buffer.writeln('');
        writeEnumTopLevel(buffer: buffer, spec: enumSpec);

        Directory(modelsDir).createSync(recursive: true);
        File(filePath).writeAsStringSync(buffer.toString());
        continue;
      }

      final unionSpec = schemaRegistry.buildUnionSpec(schemaName);
      final fields = unionSpec == null
          ? schemaRegistry.buildFieldsForClass(
              schema,
              expandRefInProperties: true,
            )
          : <FieldSpec>[];

      final conversionSpec = unionSpec == null
          ? _buildAllOfConversionSpec(schemaName: schemaName, schema: schema)
          : null;

      final importSchemas = <String>{};
      if (unionSpec != null) {
        for (final variant in unionSpec.variants) {
          for (final field in variant.fields) {
            importSchemas.addAll(field.referencedSchemas);
          }
        }
      } else {
        for (final field in fields) {
          importSchemas.addAll(field.referencedSchemas);
        }
      }

      if (conversionSpec != null) {
        importSchemas.add(conversionSpec.baseSchemaName);
      }

      final buffer = StringBuffer();
      buffer.writeln(
        "import 'package:freezed_annotation/freezed_annotation.dart';",
      );

      final imports = resolveImports(
        modelsDir,
        importSchemas,
        modelsDir,
        suffix: '.model.dart',
        excludeSchema: schemaName,
      );

      if (imports.isNotEmpty) {
        buffer.writeln('');
      }

      for (final importPath in imports) {
        buffer.writeln("import '$importPath';");
      }

      buffer.writeln('');
      buffer.writeln("part '$fileBase.freezed.dart';");
      buffer.writeln("part '$fileBase.g.dart';");
      buffer.writeln('');

      if (unionSpec != null) {
        writeFreezedUnionClassTopLevel(buffer: buffer, spec: unionSpec);
      } else {
        // 构建继承信息。
        final inheritanceSpec = conversionSpec != null
            ? InheritanceSpec(
                baseClassName: conversionSpec.baseClassName,
                baseFields: conversionSpec.baseFields,
              )
            : null;

        // 当存在继承关系时，从 fields 中排除父类已定义的字段，只保留子类新增的字段。
        final ownFields = inheritanceSpec != null
            ? _excludeBaseFields(fields, inheritanceSpec.baseFields)
            : fields;

        writeFreezedClassTopLevel(
          buffer: buffer,
          className: className,
          fields: ownFields,
          inheritanceSpec: inheritanceSpec,
        );
      }

      Directory(modelsDir).createSync(recursive: true);
      File(filePath).writeAsStringSync(buffer.toString());
    }
  }

  AllOfConversionSpec? _buildAllOfConversionSpec({
    required String schemaName,
    required Map<String, dynamic> schema,
  }) {
    final inheritanceSpec = schemaRegistry.buildInheritanceSpec(schemaName);
    if (inheritanceSpec == null) {
      return null;
    }
    if (!usedSchemas.contains(inheritanceSpec.baseSchemaName)) {
      return null;
    }

    final baseSchema = schemaRegistry.getSchema(inheritanceSpec.baseSchemaName);
    if (baseSchema == null) {
      return null;
    }

    final baseFields = schemaRegistry.buildFieldsForClass(
      baseSchema,
      expandRefInProperties: true,
    );

    return AllOfConversionSpec(
      baseSchemaName: inheritanceSpec.baseSchemaName,
      baseClassName: inheritanceSpec.baseClassName,
      baseFields: baseFields,
    );
  }

  /// 从 fields 中排除父类已定义的字段，只保留子类新增的字段。
  List<FieldSpec> _excludeBaseFields(
    List<FieldSpec> fields,
    List<FieldSpec> baseFields,
  ) {
    final baseFieldNames = baseFields.map((f) => f.name).toSet();
    return fields.where((f) => !baseFieldNames.contains(f.name)).toList();
  }
}

class AllOfConversionSpec {
  const AllOfConversionSpec({
    required this.baseSchemaName,
    required this.baseClassName,
    required this.baseFields,
  });

  final String baseSchemaName;
  final String baseClassName;
  final List<FieldSpec> baseFields;
}

class CollectorClassSpec {
  const CollectorClassSpec({
    required this.className,
    required this.fields,
    this.unionSpec,
    this.unionBaseName,
  });

  final String className;
  final List<FieldSpec> fields;
  final UnionSchemaSpec? unionSpec;
  final String? unionBaseName;
}

enum CollectableTypeKind { object, list, map }

class CollectableTypeSpec {
  const CollectableTypeSpec._({
    required this.kind,
    required this.isNullable,
    this.className,
    this.child,
  });

  const CollectableTypeSpec.object({
    required String className,
    required bool isNullable,
  }) : this._(
         kind: CollectableTypeKind.object,
         isNullable: isNullable,
         className: className,
       );

  const CollectableTypeSpec.list({
    required CollectableTypeSpec child,
    required bool isNullable,
  }) : this._(
         kind: CollectableTypeKind.list,
         isNullable: isNullable,
         child: child,
       );

  const CollectableTypeSpec.map({
    required CollectableTypeSpec child,
    required bool isNullable,
  }) : this._(
         kind: CollectableTypeKind.map,
         isNullable: isNullable,
         child: child,
       );

  final CollectableTypeKind kind;
  final bool isNullable;
  final String? className;
  final CollectableTypeSpec? child;
}
