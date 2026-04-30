import 'dart:io';

/// 读取 .env.apifox 并解析成键值对。
///
/// 仅支持最基础的 key=value 格式：
/// - 支持 # 注释行
/// - 支持空行
/// - 支持单引号/双引号包裹的值
Future<Map<String, String>> loadDotenv(String filePath) async {
  final file = File(filePath);
  if (!await file.exists()) {
    throw StateError('Missing env file: $filePath');
  }

  final lines = await file.readAsLines();
  final env = <String, String>{};

  for (final rawLine in lines) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) {
      continue;
    }

    final eqIndex = line.indexOf('=');
    if (eqIndex <= 0) {
      continue;
    }

    final key = line.substring(0, eqIndex).trim();
    var value = line.substring(eqIndex + 1).trim();

    if (value.length >= 2) {
      final startsWithSingle = value.startsWith("'");
      final startsWithDouble = value.startsWith('"');
      if ((startsWithSingle && value.endsWith("'")) ||
          (startsWithDouble && value.endsWith('"'))) {
        value = value.substring(1, value.length - 1);
      }
    }

    if (key.isNotEmpty) {
      env[key] = value;
    }
  }

  return env;
}

/// 读取必填环境变量。
String getEnv(Map<String, String> env, String key) {
  final value = env[key];
  if (value == null || value.isEmpty) {
    throw StateError('Missing env: $key in .env.apifox');
  }
  return value;
}
