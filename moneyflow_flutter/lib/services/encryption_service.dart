import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

class EncryptionService {
  static String generateSalt() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    return base64Encode(values);
  }

  static Future<String> deriveKey(String password, String saltStr) async {
    final salt = base64Decode(saltStr);
    var key = utf8.encode(password);
    
    // PBKDF2 implementation
    for (var i = 0; i < 1000; i++) {
      final hmac = Hmac(sha256, salt);
      key = Uint8List.fromList(hmac.convert(key).bytes);
    }
    
    return base64Encode(key);
  }

  static Future<Map<String, String>> encrypt(Map<String, dynamic> data, String keyBase64) async {
    final key = Key(base64Decode(keyBase64).sublist(0, 32));
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    
    final jsonString = jsonEncode(data);
    final encrypted = encrypter.encrypt(jsonString, iv: iv);
    
    return {
      'iv': base64Encode(iv.bytes),
      'data': encrypted.base64,
    };
  }

  static Future<Map<String, dynamic>> decrypt(Map<String, String> encrypted, String keyBase64) async {
    try {
      final key = Key(base64Decode(keyBase64).sublist(0, 32));
      final iv = IV(base64Decode(encrypted['iv']!));
      final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
      
      final decrypted = encrypter.decrypt64(encrypted['data']!, iv: iv);
      return jsonDecode(decrypted);
    } catch (e) {
      throw Exception('访问受限：密钥不正确或数据包已损坏。');
    }
  }
}
