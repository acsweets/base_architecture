import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import './logger.dart';

/// 执行外部命令，并在控制台显示滚动的最近 3 行输出。
Future<void> runCommand(
  List<String> command, {
  required String workingDirectory,
  required String rootDir,
  String? commandTitle,
  int detailRows = 3,
}) async {
  final useDetailWindow = commandTitle != null;
  final detailCols = _detailColumns();
  final boxHeight = detailRows + 2;
  final process = await Process.start(
    command.first,
    command.sublist(1),
    workingDirectory: workingDirectory,
    runInShell: true,
    environment: {
      'LINES': '$detailRows',
      'COLUMNS': '$detailCols',
      'TERM': 'xterm-256color',
      ...Platform.environment,
    },
  );

  final stdoutStream = process.stdout.transform(utf8.decoder);
  final stderrStream = process.stderr.transform(utf8.decoder);
  final bufferedStdoutLines = <String>[];
  final bufferedStderrLines = <String>[];

  var hasDetailLines = false;
  final detailScreen = _AnsiScreenBuffer(rows: detailRows, cols: detailCols);
  final stdoutLineCollector = _LineCollector();
  final stderrLineCollector = _LineCollector();

  void ensureDetailArea() {
    if (!hasDetailLines) {
      for (int i = 0; i < boxHeight; i++) {
        stdout.write('\u001b[2K\n');
      }
      hasDetailLines = true;
    }
    stdout.write('\u001b[${boxHeight}A');
  }

  void renderDetailLines() {
    ensureDetailArea();
    final lines = List<String>.from(detailScreen.renderLines());
    if (lines.length < detailRows) {
      lines.addAll(List<String>.filled(detailRows - lines.length, ''));
    }
    final box = _renderBox(
      lines,
      width: detailCols,
      title: commandTitle ?? 'Command Output',
    );
    for (int i = 0; i < box.length; i++) {
      stdout.write('\r\u001b[2K${box[i]}');
      if (i < box.length - 1) {
        stdout.write('\n');
      }
    }
    stdout.write('\n');
  }

  void updateDetailLines(String chunk, {required bool isError}) {
    final sanitized = relativizePaths(chunk, rootDir);
    detailScreen.write(sanitized, treatAsError: isError);
    renderDetailLines();
  }

  void collectLines(_LineCollector collector, String chunk) {
    collector.addChunk(chunk);
  }

  void flushCollectedLines(_LineCollector collector, List<String> target) {
    target.addAll(collector.flushLines());
  }

  if (useDetailWindow) {
    stdoutStream.listen((chunk) {
      updateDetailLines(chunk, isError: false);
      collectLines(stdoutLineCollector, chunk);
    });
    stderrStream.listen((chunk) {
      updateDetailLines(chunk, isError: true);
      collectLines(stderrLineCollector, chunk);
    });
  } else {
    stdoutStream.transform(const LineSplitter()).listen((line) {
      final trimmed = line.trim();
      bufferedStdoutLines.add(trimmed);
      if (trimmed.isEmpty) {
        return;
      }
      logger.info('> ${relativizePaths(trimmed, rootDir)}');
    });
    stderrStream.transform(const LineSplitter()).listen((line) {
      final trimmed = line.trim();
      bufferedStderrLines.add(trimmed);
      if (trimmed.isEmpty) {
        return;
      }
      logger.err('> ${relativizePaths(trimmed, rootDir)}');
    });
  }

  final exitCode = await process.exitCode;

  if (useDetailWindow) {
    flushCollectedLines(stdoutLineCollector, bufferedStdoutLines);
    flushCollectedLines(stderrLineCollector, bufferedStderrLines);
  }

  if (exitCode != 0) {
    logger.err('Command failed with exit code $exitCode:');
    for (final line in bufferedStdoutLines) {
      logger.info('> ${relativizePaths(line, rootDir)}');
    }
    for (final line in bufferedStderrLines) {
      logger.err('> ${relativizePaths(line, rootDir)}');
    }
    throw StateError('Command failed: ${command.join(' ')}');
  }
}

int _detailColumns() {
  const fallback = 80;
  if (!stdout.hasTerminal) {
    return fallback;
  }
  final columns = stdout.terminalColumns;
  if (columns <= 4) {
    return fallback;
  }
  final maxWidth = columns - 4;
  return maxWidth.clamp(20, 120).toInt();
}

List<String> _renderBox(
  List<String> lines, {
  required int width,
  required String title,
}) {
  final normalizedTitle = title.trim();
  final titleText = normalizedTitle.isEmpty ? '' : ' $normalizedTitle ';
  final topBorder = _buildBorder(
    left: '╭',
    right: '╮',
    width: width + 2,
    title: titleText,
  );
  final bottomBorder = _buildBorder(
    left: '╰',
    right: '╯',
    width: width + 2,
    title: '',
  );
  final body = <String>[];
  for (final line in lines) {
    body.add('│ ${_fitLine(line, width)} │');
  }
  return [topBorder, ...body, bottomBorder];
}

String _buildBorder({
  required String left,
  required String right,
  required int width,
  required String title,
}) {
  if (title.isEmpty) {
    return '$left${'─' * width}$right';
  }
  final truncatedTitle = title.length > width
      ? title.substring(0, width)
      : title;
  final remaining = width - truncatedTitle.length;
  return '$left$truncatedTitle${'─' * remaining}$right';
}

String _fitLine(String line, int width) {
  final truncated = line.length > width ? line.substring(0, width) : line;
  return truncated.padRight(width);
}

class _LineCollector {
  final StringBuffer _buffer = StringBuffer();
  final List<String> _lines = <String>[];

  void addChunk(String chunk) {
    final cleaned = _stripAnsi(chunk).replaceAll('\r', '\n');
    _buffer.write(cleaned);
    final content = _buffer.toString();
    final parts = content.split('\n');
    if (parts.length <= 1) {
      return;
    }
    for (int i = 0; i < parts.length - 1; i++) {
      final line = parts[i].trim();
      if (line.isNotEmpty) {
        _lines.add(line);
      }
    }
    _buffer.clear();
    _buffer.write(parts.last);
  }

  List<String> flushLines() {
    final remaining = _buffer.toString().trim();
    if (remaining.isNotEmpty) {
      _lines.add(remaining);
    }
    _buffer.clear();
    final result = List<String>.from(_lines);
    _lines.clear();
    return result;
  }
}

class _AnsiScreenBuffer {
  _AnsiScreenBuffer({required this.rows, required this.cols})
    : _cells = List.generate(rows, (_) => List<int>.filled(cols, 32));

  final int rows;
  final int cols;
  final List<List<int>> _cells;

  int _row = 0;
  int _col = 0;
  StringBuffer? _escapeBuffer;
  bool _pendingScroll = false;

  void write(String chunk, {required bool treatAsError}) {
    for (final codePoint in chunk.runes) {
      _writeCodePoint(codePoint);
    }
    if (treatAsError) {
      _markErrorLine();
    }
  }

  List<String> renderLines() {
    return List<String>.generate(rows, (index) {
      final line = String.fromCharCodes(_cells[index]);
      return line.trimRight();
    });
  }

  void _writeCodePoint(int codePoint) {
    if (_escapeBuffer != null) {
      _consumeEscape(codePoint);
      return;
    }

    if (codePoint == 0x1B) {
      _escapeBuffer = StringBuffer();
      return;
    }

    switch (codePoint) {
      case 0x0A:
        _newline();
        return;
      case 0x0D:
        _carriageReturn();
        return;
      case 0x08:
        _backspace();
        return;
      default:
        _writeChar(codePoint);
    }
  }

  void _consumeEscape(int codePoint) {
    _escapeBuffer!.writeCharCode(codePoint);
    if (codePoint < 0x40 || codePoint > 0x7E) {
      return;
    }
    final sequence = _escapeBuffer!.toString();
    _escapeBuffer = null;
    if (sequence.startsWith('[')) {
      _handleCsi(sequence.substring(1));
    }
  }

  void _handleCsi(String sequence) {
    if (sequence.isEmpty) {
      return;
    }
    final command = sequence.substring(sequence.length - 1);
    final paramsText = sequence.substring(0, sequence.length - 1);
    final params = paramsText.isEmpty
        ? <int>[]
        : paramsText
              .split(';')
              .map((value) => int.tryParse(value) ?? 0)
              .toList();
    switch (command) {
      case 'A':
        _moveCursor(-_param(params, 0, 1), 0);
        return;
      case 'B':
        _moveCursor(_param(params, 0, 1), 0);
        return;
      case 'C':
        _moveCursor(0, _param(params, 0, 1));
        return;
      case 'D':
        _moveCursor(0, -_param(params, 0, 1));
        return;
      case 'H':
      case 'f':
        final row = _param(params, 0, 1) - 1;
        final col = _param(params, 1, 1) - 1;
        _setCursor(row, col);
        return;
      case 'J':
        _clearDisplay(_param(params, 0, 0));
        return;
      case 'K':
        _clearLine(_param(params, 0, 0));
        return;
      case 'm':
        return;
      default:
        return;
    }
  }

  int _param(List<int> params, int index, int fallback) {
    if (index >= params.length) {
      return fallback;
    }
    final value = params[index];
    return value == 0 ? fallback : value;
  }

  void _writeChar(int codePoint) {
    if (_pendingScroll) {
      _scroll();
      _pendingScroll = false;
      _row = rows - 1;
      _col = 0;
    }
    if (_row < 0 || _row >= rows) {
      return;
    }
    if (_col < 0 || _col >= cols) {
      return;
    }
    _cells[_row][_col] = codePoint;
    _col++;
    if (_col >= cols) {
      _col = 0;
      _newline();
    }
  }

  void _newline() {
    _col = 0;
    if (_row >= rows - 1) {
      _pendingScroll = true;
      return;
    }
    _row++;
  }

  void _carriageReturn() {
    _pendingScroll = false;
    _col = 0;
  }

  void _backspace() {
    _col = (_col - 1).clamp(0, cols - 1).toInt();
    _cells[_row][_col] = 32;
  }

  void _scroll() {
    _cells.removeAt(0);
    _cells.add(List<int>.filled(cols, 32));
  }

  void _moveCursor(int rowDelta, int colDelta) {
    _pendingScroll = false;
    _setCursor(_row + rowDelta, _col + colDelta);
  }

  void _setCursor(int row, int col) {
    _pendingScroll = false;
    _row = row.clamp(0, rows - 1).toInt();
    _col = col.clamp(0, cols - 1).toInt();
  }

  void _clearDisplay(int mode) {
    _pendingScroll = false;
    if (mode == 2) {
      for (int row = 0; row < rows; row++) {
        _clearRow(row);
      }
      _setCursor(0, 0);
      return;
    }
    if (mode == 1) {
      for (int row = 0; row <= _row; row++) {
        _clearRow(row);
      }
      return;
    }
    _clearLine(0);
    for (int row = _row + 1; row < rows; row++) {
      _clearRow(row);
    }
  }

  void _clearLine(int mode) {
    _pendingScroll = false;
    if (mode == 2) {
      _clearRow(_row);
      return;
    }
    if (mode == 1) {
      for (int col = 0; col <= _col; col++) {
        _cells[_row][col] = 32;
      }
      return;
    }
    for (int col = _col; col < cols; col++) {
      _cells[_row][col] = 32;
    }
  }

  void _clearRow(int row) {
    for (int col = 0; col < cols; col++) {
      _cells[row][col] = 32;
    }
  }

  void _markErrorLine() {
    final row = _row.clamp(0, rows - 1);
    final prefix = '[ERR] ';
    for (int i = 0; i < prefix.length && i < cols; i++) {
      _cells[row][i] = prefix.codeUnitAt(i);
    }
  }
}

String _stripAnsi(String input) {
  final pattern = RegExp('${String.fromCharCode(0x1B)}\\[[0-?]*[ -/]*[@-~]');
  return input.replaceAll(pattern, '');
}

/// 将日志中的绝对路径替换为相对路径，便于阅读。
String relativizePaths(String line, String rootDir) {
  final normalizedRoot = p.normalize(rootDir);
  final rootPattern = RegExp('${RegExp.escape(normalizedRoot)}[^\\s]*');
  return line.replaceAllMapped(rootPattern, (match) {
    final absPath = match.group(0);
    if (absPath == null) {
      return match.group(0) ?? '';
    }
    return p.relative(absPath, from: normalizedRoot);
  });
}
