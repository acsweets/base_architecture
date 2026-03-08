void main() {
  // 用户提供的乱码样本
  final garbled = '栀琀琀瀀猀㨀⼀⼀猀漀椀愀⸀稀栀椀栀甀⸀挀漀洀';
  print('乱码: $garbled');
  print('长度: ${garbled.length}');
  print('');

  // 分析每个字符
  for (int i = 0; i < garbled.length; i++) {
    final code = garbled.codeUnitAt(i);
    final swapped = ((code & 0xFF) << 8) | ((code >> 8) & 0xFF);
    print(
      '  [$i] U+${code.toRadixString(16).padLeft(4, '0')} -> swap -> U+${swapped.toRadixString(16).padLeft(4, '0')} = ${String.fromCharCode(swapped)}',
    );
  }

  print('');

  // 完整还原测试
  final buffer = StringBuffer();
  for (int i = 0; i < garbled.length; i++) {
    final code = garbled.codeUnitAt(i);
    final swapped = ((code & 0xFF) << 8) | ((code >> 8) & 0xFF);
    if (swapped >= 0x20 && swapped <= 0x7E) {
      buffer.writeCharCode(swapped);
    } else if (code >= 0x20 && code <= 0x7E) {
      buffer.writeCharCode(code);
    } else {
      buffer.writeCharCode(code);
    }
  }
  print('还原结果: ${buffer.toString()}');

  // 检测逻辑测试
  int swappedCount = 0;
  final checkLength = garbled.length < 10 ? garbled.length : 10;
  for (int i = 0; i < checkLength; i++) {
    final code = garbled.codeUnitAt(i);
    if (code >= 0x2000 && code <= 0x7F00 && code % 0x100 == 0) {
      swappedCount++;
    }
  }
  print('检测到字节交换字符数: $swappedCount / $checkLength');
}
