import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart';
import 'package:pointycastle/export.dart';

class EncryptionService {
  static String generateSalt() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    return base64Encode(values);
  }

  static Future<String> deriveKey(String password, String saltStr) async {
    final salt = base64Decode(saltStr);
    
    // 使用标准 PBKDF2 实现，与 CryptoJS 兼容
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    final params = Pbkdf2Parameters(salt, 1000, 32); // 1000 iterations, 32 bytes (256 bits)
    
    derivator.init(params);
    final key = derivator.process(Uint8List.fromList(utf8.encode(password)));
    
    // 返回 Hex 字符串，与 React 版本一致
    return key.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
  }

  static Future<Map<String, String>> encrypt(Map<String, dynamic> data, String keyHex) async {
    // 将 Hex 字符串转换为字节
    final keyBytes = _hexToBytes(keyHex);
    final key = Key(keyBytes);
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    
    final jsonString = jsonEncode(data);
    final encrypted = encrypter.encrypt(jsonString, iv: iv);
    
    return {
      'iv': base64Encode(iv.bytes),
      'data': encrypted.base64,
    };
  }

  static Future<Map<String, dynamic>> decrypt(Map<String, String> encrypted, String keyHex) async {
    try {
      // 将 Hex 字符串转换为字节
      final keyBytes = _hexToBytes(keyHex);
      final key = Key(keyBytes);
      final iv = IV(base64Decode(encrypted['iv']!));
      final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
      
      final decrypted = encrypter.decrypt64(encrypted['data']!, iv: iv);
      return jsonDecode(decrypted);
    } catch (e) {
      throw Exception('访问受限：密钥不正确或数据包已损坏。');
    }
  }

  /// 单条记录加密（encryptRecord 与 encrypt 语义完全一致，是便捷别名）
  static Future<Map<String, String>> encryptRecord(
      Map<String, dynamic> data, String keyHex) async {
    return encrypt(data, keyHex);
  }

  /// 单条记录解密（decryptRecord 与 decrypt 语义完全一致，是便捷别名）
  static Future<Map<String, dynamic>> decryptRecord(
      Map<String, String> encrypted, String keyHex) async {
    return decrypt(encrypted, keyHex);
  }

  /// 将 Hex 字符串转换为字节数组
  static Uint8List _hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < hex.length; i += 2) {
      result[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return result;
  }
}
