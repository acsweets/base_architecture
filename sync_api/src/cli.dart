import 'dart:io';

import 'package:path/path.dart' as p;

/// 命令行参数解析结果。
class CliOptions {
  const CliOptions({required this.cleanBuild, required this.filter});

  /// 是否清理旧生成目录。
  final bool cleanBuild;

  /// 仅同步匹配指定前缀的 API 路径。
  final String? filter;
}

/// 解析命令行参数。
CliOptions parseArgs(List<String> args) {
  if (args.contains('--help') || args.contains('-h')) {
    _printUsage();
    exit(0);
  }

  var cleanBuild = false;
  String? filter;

  for (int i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--clean-build') {
      cleanBuild = true;
      continue;
    }

    if (arg == '--filter') {
      if (i + 1 < args.length) {
        filter = args[i + 1];
        i++;
      }
      continue;
    }

    if (arg.startsWith('--filter=')) {
      filter = arg.substring('--filter='.length);
    }
  }

  return CliOptions(cleanBuild: cleanBuild, filter: filter);
}

void _printUsage() {
  stdout.writeln('ApiFox 同步脚本');
  stdout.writeln('');
  stdout.writeln('用法：');
  stdout.writeln('  dart run scripts/sync_api/main.dart [options]');
  stdout.writeln('');
  stdout.writeln('选项：');
  stdout.writeln('  --clean-build        清理旧生成目录后再生成');
  stdout.writeln('  --filter <prefix>    仅同步指定路径前缀的接口');
  stdout.writeln('  -h, --help           显示帮助信息');
  stdout.writeln('');
  stdout.writeln('示例：');
  stdout.writeln(
    '  dart run scripts/sync_api/main.dart --filter /api/passport/',
  );
}

/// 向上查找项目根目录（以 pubspec.yaml 为标志）。
String findProjectRoot() {
  var dir = Directory.current;
  while (true) {
    final pubspec = File(p.join(dir.path, 'pubspec.yaml'));
    if (pubspec.existsSync()) {
      return dir.path;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      return Directory.current.path;
    }
    dir = parent;
  }
}
