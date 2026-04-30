import 'dart:convert';
import 'dart:io';

/// 调用 ApiFox 导出 OpenAPI 文档。
///
/// 使用 dart:io HttpClient 直接发送请求，不依赖项目内的 Dio 封装，
/// 因为此脚本作为独立工具运行，不走项目 baseUrl 和拦截器。
Future<Map<String, dynamic>> fetchOpenApiDoc({
  required String projectId,
  required String token,
  String? folderId,
  String? moduleId,
}) async {
  final url = Uri.parse(
    'https://api.apifox.com/v1/projects/$projectId/export-openapi?locale=zh-CN',
  );

  // 如果指定了 folderId 则只导出该目录，否则导出整个项目
  final Map<String, dynamic> scope;
  if (folderId != null && folderId.isNotEmpty) {
    scope = {
      'type': 'SELECTED_FOLDERS',
      'selectedFolderIds': [int.tryParse(folderId) ?? folderId],
    };
  } else {
    scope = {'type': 'ALL'};
  }

  final body = <String, dynamic>{
    'scope': scope,
    'options': {
      'includeApifoxExtensionProperties': true,
      'addFoldersToTags': true,
    },
    'oasVersion': '3.1',
    'exportFormat': 'JSON',
  };

  // moduleId 是顶层参数，用于指定导出哪个模块
  if (moduleId != null && moduleId.isNotEmpty) {
    body['moduleId'] = int.tryParse(moduleId) ?? moduleId;
  }

  // 调试：打印请求 scope
  stdout.writeln('[ApiFox] Request scope: ${jsonEncode(scope)}');
  if (moduleId != null) {
    stdout.writeln('[ApiFox] moduleId: $moduleId');
  }

  final client = HttpClient();
  try {
    final request = await client.postUrl(url);
    request.headers.set('X-Apifox-Api-Version', '2024-03-28');
    request.headers.set('Authorization', 'Bearer $token');
    request.headers.set('Content-Type', 'application/json');
    request.write(jsonEncode(body));

    final response = await request.close();
    final statusCode = response.statusCode;

    if (statusCode < 200 || statusCode >= 300) {
      final errorBody = await response.transform(utf8.decoder).join();
      throw StateError(
        'ApiFox request failed: $statusCode ${response.reasonPhrase}\n$errorBody',
      );
    }

    // 读取原始字节并解码为 UTF-8
    final bytes = await response.fold<List<int>>(
      <int>[],
      (prev, chunk) => prev..addAll(chunk),
    );
    final data = utf8.decode(bytes, allowMalformed: true);

    if (data.isEmpty) {
      throw StateError('ApiFox response is empty');
    }

    final parsed = jsonDecode(normalizeUtf8(data));
    if (parsed is Map<String, dynamic>) {
      return parsed;
    }
    if (parsed is Map) {
      return parsed.cast<String, dynamic>();
    }

    throw StateError(
      'ApiFox response is not a JSON object: ${parsed.runtimeType}',
    );
  } finally {
    client.close();
  }
}

/// 兼容部分 ApiFox 返回的 latin1 编码问题。
String normalizeUtf8(String input) {
  try {
    final bytes = latin1.encode(input);
    return utf8.decode(bytes);
  } catch (_) {
    return input;
  }
}
