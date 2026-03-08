import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt;

/// AES-CBC 加密/解密工具
/// 与服务端 CryptoJS AES-CBC-PKCS7 加密方案对齐
/// Key: 32 字节（256 位），IV: 随机 16 字节拼接在密文前
class CryptoUtil {
  CryptoUtil._();

  /// AES Key（与服务端一致的 WordArray）
  /// [0x8f1be793, 0xfd24ca6, 0x8d1eb59f, 0x3c7a0d6e,
  ///  0x2f8c4b9d, 0x5e1a7f3b, 0xc6d2e8b, 0x4a9c5d1f]
  static final Uint8List _keyBytes = _wordsToBytes([
    0x8f1be793,
    0x0fd24ca6,
    0x8d1eb59f,
    0x3c7a0d6e,
    0x2f8c4b9d,
    0x5e1a7f3b,
    0x0c6d2e8b,
    0x4a9c5d1f,
  ]);

  static final encrypt.Key _key = encrypt.Key(_keyBytes);

  /// 将 CryptoJS WordArray 的 int32 数组转为字节数组
  static Uint8List _wordsToBytes(List<int> words) {
    final bytes = ByteData(words.length * 4);
    for (var i = 0; i < words.length; i++) {
      bytes.setUint32(i * 4, words[i]);
    }
    return bytes.buffer.asUint8List();
  }

  /// 生成随机 IV（16 字节）
  static Uint8List _randomIV() {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));
  }

  /// AES-CBC 加密
  /// 返回 Base64 字符串，格式：IV(16字节) + ciphertext
  static String encryptAES(dynamic data) {
    final plainText = data is String ? data : json.encode(data);
    final ivBytes = _randomIV();
    final iv = encrypt.IV(ivBytes);

    final encrypter = encrypt.Encrypter(
      encrypt.AES(_key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'),
    );
    final encrypted = encrypter.encryptBytes(utf8.encode(plainText), iv: iv);

    // IV + ciphertext 拼接后 Base64
    final combined = Uint8List.fromList([...ivBytes, ...encrypted.bytes]);
    return base64.encode(combined);
  }

  /// AES-CBC 解密
  /// 输入 Base64 字符串，前 16 字节为 IV，剩余为密文
  static String decryptAES(String base64Str) {
    final allBytes = base64.decode(base64Str);
    if (allBytes.length < 16) {
      throw FormatException('Encrypted data too short: ${allBytes.length}');
    }

    final ivBytes = allBytes.sublist(0, 16);
    final cipherBytes = allBytes.sublist(16);

    final iv = encrypt.IV(Uint8List.fromList(ivBytes));
    final encrypter = encrypt.Encrypter(
      encrypt.AES(_key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'),
    );

    return encrypter.decrypt(
      encrypt.Encrypted(Uint8List.fromList(cipherBytes)),
      iv: iv,
    );
  }

  /// 解密并解析为 JSON Map
  /// 如果解密结果不是合法 JSON，返回 null
  static Map<String, dynamic>? decryptAsJson(String base64Str) {
    final plainText = decryptAES(base64Str);
    try {
      final decoded = json.decode(plainText);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}
