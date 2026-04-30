import 'package:path/path.dart' as p;

import './src/apifox_client.dart';
import './src/cli.dart';
import './src/dotenv.dart';
import './src/generator.dart';
import './src/logger.dart';

/// 脚本入口：加载环境配置、拉取 OpenAPI 文档并触发生成。
Future<void> main(List<String> args) async {
  logger.info('Auklet ApiFox sync starting...');
  final options = parseArgs(args);
  final rootDir = findProjectRoot();

  final envProgress = logger.progress('Loading .env.apifox');
  final env = await loadDotenv(p.join(rootDir, '.env.apifox'));
  envProgress.complete('Loaded .env.apifox');

  final projectId = getEnv(env, 'APIFOX_PROJECT_ID');
  final folderId = env['APIFOX_FOLDER_ID'];
  final moduleId = env['APIFOX_MODULE_ID'];
  final token = getEnv(env, 'APIFOX_API_TOKEN');

  final fetchProgress = logger.progress('Fetching OpenAPI document');
  final openApi = await fetchOpenApiDoc(
    projectId: projectId,
    token: token,
    folderId: folderId,
    moduleId: moduleId,
  );
  fetchProgress.complete('Fetched OpenAPI document');

  // 调试：打印返回的接口数量和 tags
  final paths = openApi['paths'];
  final tags = openApi['tags'];
  logger.info('OpenAPI paths count: ${paths is Map ? paths.length : 0}');
  if (tags is List) {
    logger.info(
      'OpenAPI tags: ${tags.map((t) => t is Map ? t['name'] : t).toList()}',
    );
  }

  // 调试：打印 /api/upload/presign 的 response schema
  if (paths is Map) {
    final uploadPath = paths['/api/upload/presign'];
    if (uploadPath is Map && uploadPath['post'] is Map) {
      final post = uploadPath['post'] as Map;
      final responses = post['responses'];
      if (responses is Map && responses['200'] is Map) {
        final resp200 = responses['200'] as Map;
        final content = resp200['content'];
        if (content is Map && content['application/json'] is Map) {
          final jsonContent = content['application/json'] as Map;
          final schema = jsonContent['schema'];
          logger.info('upload/presign response schema: $schema');
        } else {
          logger.info(
            'upload/presign no application/json content, content keys: ${content is Map ? content.keys.toList() : content}',
          );
        }
      } else {
        logger.info('upload/presign no 200 response');
      }
    } else {
      logger.info('upload/presign path not found');
    }

    // 调试：打印 /api/map/route/plan 的 response schema
    final routePath = paths['/api/map/route/plan'];
    if (routePath is Map && routePath['post'] is Map) {
      final post = routePath['post'] as Map;
      final responses = post['responses'];
      if (responses is Map && responses['200'] is Map) {
        final resp200 = responses['200'] as Map;
        final content = resp200['content'];
        if (content is Map && content['application/json'] is Map) {
          final jsonContent = content['application/json'] as Map;
          final schema = jsonContent['schema'];
          logger.info('map/route/plan response schema: $schema');
        } else {
          logger.info('map/route/plan no application/json, content: $content');
        }
      } else {
        logger.info(
          'map/route/plan responses keys: ${responses is Map ? responses.keys.toList() : responses}',
        );
      }
    } else {
      logger.info('map/route/plan path not found or no post method');
    }
  }

  logger.info('Generating RPC files...');
  final generator = OpenApiGenerator(
    rootDir: rootDir,
    openApi: openApi,
    filter: options.filter,
    cleanBuild: options.cleanBuild,
  );

  await generator.generate();
  logger.success('ApiFox sync completed.');
}
