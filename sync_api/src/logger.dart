import 'dart:io';

/// ANSI 颜色码
class _AnsiColor {
  static const reset = '\x1B[0m';
  static const green = '\x1B[32m';
  static const yellow = '\x1B[33m';
  static const red = '\x1B[31m';
  static const cyan = '\x1B[36m';
  static const gray = '\x1B[90m';
}

/// 进度指示器，模拟 mason_logger 的 Progress API。
class Progress {
  Progress(this._message) {
    stdout.write('${_AnsiColor.cyan}⏳ $_message...${_AnsiColor.reset}');
  }

  final String _message;

  /// 完成进度，打印完成信息。
  void complete([String? message]) {
    stdout.write('\r');
    stdout.writeln(
      '${_AnsiColor.green}✅ ${message ?? _message}${_AnsiColor.reset}',
    );
  }

  /// 进度失败，打印失败信息。
  void fail([String? message]) {
    stdout.write('\r');
    stdout.writeln(
      '${_AnsiColor.red}❌ ${message ?? _message}${_AnsiColor.reset}',
    );
  }
}

/// 统一的日志输出工具，对齐项目 [lib/utils/log_util.dart] 的风格。
///
/// 提供 info / err / success / warn / progress 等方法，
/// 保持与原 mason_logger 相同的调用方式。
class Logger {
  /// 信息日志
  void info(String message) {
    stdout.writeln('${_AnsiColor.cyan}ℹ️  $message${_AnsiColor.reset}');
  }

  /// 错误日志
  void err(String message) {
    stderr.writeln('${_AnsiColor.red}❌ $message${_AnsiColor.reset}');
  }

  /// 成功日志
  void success(String message) {
    stdout.writeln('${_AnsiColor.green}✅ $message${_AnsiColor.reset}');
  }

  /// 警告日志
  void warn(String message) {
    stdout.writeln('${_AnsiColor.yellow}⚠️  $message${_AnsiColor.reset}');
  }

  /// 调试日志（灰色）
  void debug(String message) {
    stdout.writeln('${_AnsiColor.gray}🔍 $message${_AnsiColor.reset}');
  }

  /// 开始一个进度指示器
  Progress progress(String message) => Progress(message);
}

/// 全局 logger 实例，脚本中直接使用。
final Logger logger = Logger();
