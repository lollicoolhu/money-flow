import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';

/// 数据库服务：远程 API 模式
class DatabaseService {
  static const String _defaultUrl = 'http://localhost:3000/api';
  static String _serverUrl = _defaultUrl;

  /// 获取服务器地址
  static String get url => _serverUrl;

  /// 设置服务器地址
  static void setServerUrl(String url) {
    _serverUrl = url;
  }

  /// API 请求
  static Future<dynamic> _apiRequest(String path, {String method = 'GET', Map<String, dynamic>? body}) async {
    try {
      final url = Uri.parse('$_serverUrl$path');
      http.Response response;

      if (method == 'GET') {
        response = await http.get(url, headers: {'Content-Type': 'application/json'});
      } else if (method == 'DELETE') {
        response = await http.delete(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );
      } else if (method == 'PUT') {
        response = await http.put(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );
      } else {
        response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );
      }

      if (!response.ok) {
        if (response.statusCode == 404 && path.contains('/user')) {
          return null;
        }
        throw Exception('远程响应异常 (${response.statusCode})');
      }

      return jsonDecode(response.body);
    } catch (err) {
      throw Exception('无法连接至服务器: $err');
    }
  }

  /// 查找用户
  static Future<User?> findUser(String username) async {
    final result = await _apiRequest('/auth/user?username=${Uri.encodeComponent(username)}');
    return result != null ? User.fromJson(result) : null;
  }

  /// 注册用户
  static Future<void> registerUser(User user) async {
    await _apiRequest('/auth/register', method: 'POST', body: user.toJson());
  }

  /// 获取保险库
  static Future<Map<String, dynamic>?> getVault(String username) async {
    final result = await _apiRequest('/vault?username=${Uri.encodeComponent(username)}');
    return result != null ? Map<String, dynamic>.from(result) : null;
  }

  /// 保存保险库
  static Future<void> saveVault(String username, Map<String, String> vault) async {
    await _apiRequest('/vault/save', method: 'POST', body: {
      'username': username,
      ...vault,
    });
  }

  /// 检查用户是否存在
  static Future<bool> checkUserExists(String username) async {
    final result = await _apiRequest('/users/check/${Uri.encodeComponent(username)}');
    return result != null && result['exists'] == true;
  }

  /// 通用 GET 请求
  static Future<Map<String, dynamic>> get(String path) async {
    return await _apiRequest(path, method: 'GET');
  }

  /// 通用 POST 请求
  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    return await _apiRequest(path, method: 'POST', body: body);
  }

  /// 通用 PUT 请求
  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) async {
    return await _apiRequest(path, method: 'PUT', body: body);
  }

  /// 通用 DELETE 请求
  static Future<Map<String, dynamic>> delete(String path, [Map<String, dynamic>? body]) async {
    return await _apiRequest(path, method: 'DELETE', body: body);
  }
}

/// HTTP Response 扩展
extension on http.Response {
  bool get ok => statusCode >= 200 && statusCode < 300;
}
