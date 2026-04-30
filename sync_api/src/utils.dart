import 'package:path/path.dart' as p;

/// 将路径转换为文件名基础（用于 *.api.dart）。
String pathToFileBase(String path) {
  final normalized = path.replaceAll(RegExp(r'[{}]'), '');
  final ascii = _nonAsciiToIdentifier(normalized);
  return ascii
      .replaceAll('/', '_')
      .replaceAll('-', '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceFirst(RegExp(r'^_+'), '')
      .toLowerCase();
}

/// 将路径转换为 PascalCase 类名。
/// 支持中文等非 ASCII 字符——会被转为基于 Unicode 码点的合法标识符。
String pathToPascal(String path) {
  final normalized = path.replaceAll(RegExp(r'[{}]'), '');
  final ascii = _nonAsciiToIdentifier(normalized);
  final parts = ascii.split(RegExp(r'[^a-zA-Z0-9]+'));
  return parts.where((p) => p.isNotEmpty).map(capitalize).join();
}

/// 将路径转换为 camelCase 变量名。
String pathToCamel(String path) {
  final pascal = pathToPascal(path);
  if (pascal.isEmpty) {
    return 'api';
  }
  return pascal[0].toLowerCase() + pascal.substring(1);
}

/// 将字符串中的非 ASCII 字符转为合法的 ASCII 标识符片段。
/// 每个非 ASCII 字符转为 `Uxxxx` 格式（大写十六进制码点）。
String _nonAsciiToIdentifier(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune <= 127) {
      buffer.writeCharCode(rune);
    } else {
      buffer.write('U${rune.toRadixString(16).padLeft(4, '0').toUpperCase()}');
    }
  }
  return buffer.toString();
}

/// 统一剥离 /api/ 前缀，保证调用层路径一致。
String stripApiPrefix(String path) {
  if (path.startsWith('/api/')) {
    return '/${path.substring(5)}';
  }
  return path;
}

/// 任意字符串转 camelCase。
String toCamelCase(String input) {
  final ascii = _nonAsciiToIdentifier(input);
  final parts = ascii.split(RegExp(r'[^a-zA-Z0-9]+'));
  if (parts.isEmpty) {
    return input;
  }
  final first = parts.first.isEmpty
      ? ''
      : parts.first[0].toLowerCase() + parts.first.substring(1);
  final rest = parts.skip(1).where((p) => p.isNotEmpty).map(capitalize).join();
  return '$first$rest';
}

/// 任意字符串转 PascalCase。
String toPascalCase(String input) {
  final ascii = _nonAsciiToIdentifier(input);
  final parts = ascii.split(RegExp(r'[^a-zA-Z0-9]+'));
  return parts.where((p) => p.isNotEmpty).map(capitalize).join();
}

/// 任意字符串转 snake_case。
/// 特殊的，如果形如 "XMLHttpRequestXXX"，则转换为 "xml_http_request_xxx"。
String toSnakeCase(String input) {
  final ascii = _nonAsciiToIdentifier(input);
  final upperCaseRegex = RegExp(r'[A-Z]');
  final lowerCaseRegex = RegExp(r'[a-z0-9]');
  final buffer = StringBuffer();
  var isUpper = false;
  for (int i = 0; i < ascii.length; i++) {
    final char = ascii[i];
    if (upperCaseRegex.hasMatch(char)) {
      if (i > 0) {
        if (!isUpper ||
            (i + 1 < ascii.length && !upperCaseRegex.hasMatch(ascii[i + 1]))) {
          buffer.write('_');
        }
      }
      buffer.write(char.toLowerCase());
      isUpper = true;
    } else if (lowerCaseRegex.hasMatch(char)) {
      buffer.write(char);
      isUpper = false;
    } else {
      buffer.write('_');
      isUpper = false;
    }
  }

  return buffer
      .toString()
      .replaceAll(RegExp(r'__+'), '_')
      .replaceAll(RegExp(r'^_+'), '')
      .replaceAll(RegExp(r'_+$'), '');
}

/// 将首字母大写。
String capitalize(String input) {
  if (input.isEmpty) {
    return input;
  }
  return input[0].toUpperCase() + input.substring(1);
}

/// 解析组件 schema 的名称。
String? refToName(String ref) {
  const prefix = '#/components/schemas/';
  if (ref.startsWith(prefix)) {
    return ref.substring(prefix.length);
  }
  return null;
}

/// 解析 import 路径并去重排序。
List<String> resolveImports(
  String fromDir,
  Set<String> schemaNames,
  String modelsDir, {
  required String suffix,
  String? excludeSchema,
}) {
  final imports = <String>{};
  for (final name in schemaNames) {
    if (excludeSchema != null && name == excludeSchema) {
      continue;
    }
    final fileName = '${toSnakeCase(name)}$suffix';
    final filePath = p.join(modelsDir, fileName);
    final relative = p.relative(filePath, from: fromDir);
    imports.add(relative.startsWith('.') ? relative : './$relative');
  }
  final list = imports.toList()..sort();
  return list;
}

/// 将 Dart 字面量转为可直接写入源码的字符串。
String dartLiteral(Object? value) {
  if (value == null) {
    return 'null';
  }
  if (value is String) {
    return "'${value.replaceAll("'", "\\'")}'";
  }
  if (value is bool || value is num) {
    return value.toString();
  }
  if (value is List) {
    final items = value.map(dartLiteral).join(', ');
    return '[$items]';
  }
  if (value is Map) {
    final entries = value.entries
        .map((entry) {
          final key = entry.key.toString();
          final val = dartLiteral(entry.value);
          return "'$key': $val";
        })
        .join(', ');
    return '{$entries}';
  }
  return "'${value.toString().replaceAll("'", "\\'")}'";
}

/// Freezed mixin 名称。
String freezedMixinName(String className) => '_\$$className';
