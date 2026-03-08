void main() {
  // 用户提供的更完整乱码（包含 query string 部分）
  // 从用户消息中提取的特殊字符：㼀 㴀 ☀ ─ 等
  final samples = ['㼀', '㴀', '☀', '─'];

  for (final ch in samples) {
    final code = ch.codeUnitAt(0);
    final swapped = ((code & 0xFF) << 8) | ((code >> 8) & 0xFF);
    final isModZero = code % 0x100 == 0;
    print(
      '$ch U+${code.toRadixString(16).padLeft(4, '0')} -> swap -> U+${swapped.toRadixString(16).padLeft(4, '0')} = ${String.fromCharCode(swapped)}  mod256==0: $isModZero',
    );
  }

  // 测试 '?' = 0x3F -> 0x3F00 = 㼀
  print('');
  print('? -> ${0x3F00.toRadixString(16)} -> ${String.fromCharCode(0x3F00)}');
  print('= -> ${0x3D00.toRadixString(16)} -> ${String.fromCharCode(0x3D00)}');
  print('& -> ${0x2600.toRadixString(16)} -> ${String.fromCharCode(0x2600)}');

  // ☀ 是 U+2600，交换后是 0x0026 = '&'
  print('');
  final ampCode = '☀'.codeUnitAt(0);
  print('☀ code: ${ampCode.toRadixString(16)} mod256: ${ampCode % 0x100}');
  // 0x2600 % 0x100 = 0，OK

  // ─ 是 U+2500，交换后是 0x0025 = '%'
  final pctCode = '─'.codeUnitAt(0);
  print('─ code: ${pctCode.toRadixString(16)} mod256: ${pctCode % 0x100}');
}
