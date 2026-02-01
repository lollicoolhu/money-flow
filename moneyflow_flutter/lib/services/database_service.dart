import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';

/// 数据库服务：支持演示模式 (Mock) 和远程 API 模式
class DatabaseService {
  static const String _storageKeyMock = 'MF_USE_MOCK_MODE';
  static const String _storageKeyUrl = 'MF_SERVER_URL';
  
  // 不同环境的服务器配置
  static const String _devUrl = 'http://localhost:2096/api';
  static const String _prodDirectUrl = 'https://bwhpass.2010100.xyz:2087/api';
  static const String _prodProxyUrl = '/api'; // 使用相对路径，同域名访问
  
  // 根据环境选择默认 URL
  static String get _defaultUrl {
    if (kDebugMode) {
      return _devUrl;
    } else {
      // 生产环境使用 Pages Functions 代理（同域名，避免混合内容问题）
      return _prodProxyUrl;
    }
  }
  
  static bool _useMock = false;
  static String _serverUrl = _defaultUrl;
  static bool _initialized = false;

  /// 初始化服务
  static Future<void> initialize() async {
    if (_initialized) return;
    
    final prefs = await SharedPreferences.getInstance();
    _useMock = prefs.getBool(_storageKeyMock) ?? false;
    _serverUrl = prefs.getString(_storageKeyUrl) ?? _defaultUrl;
    _initialized = true;
    
    // 在调试模式下打印配置信息
    if (kDebugMode) {
      print('DatabaseService initialized:');
      print('  Mock mode: $_useMock');
      print('  Server URL: $_serverUrl');
      print('  Environment: ${kDebugMode ? "Development" : "Production"}');
    }
  }

  /// 是否使用演示模式
  static bool get isMock => _useMock;

  /// 获取服务器地址
  static String get url => _serverUrl;

  /// 设置演示模式
  static Future<void> setMockMode(bool enabled) async {
    _useMock = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_storageKeyMock, enabled);
  }

  /// 设置服务器地址
  static Future<void> setServerUrl(String url) async {
    _serverUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKeyUrl, url);
  }
  
  /// 获取可用的服务器选项
  static List<Map<String, String>> getServerOptions() {
    return [
      {
        'name': '开发服务器',
        'url': _devUrl,
        'description': '本地开发环境'
      },
      {
        'name': '生产服务器 (HTTPS)',
        'url': _prodDirectUrl,
        'description': 'HTTPS 直连 (端口 2087)，安全可靠'
      },
      {
        'name': '生产服务器 (代理)',
        'url': _prodProxyUrl,
        'description': '通过 Pages Functions 代理 (备用方案)'
      },
    ];
  }
  
  /// 测试服务器连接
  static Future<bool> testConnection([String? testUrl]) async {
    final url = testUrl ?? _serverUrl;
    try {
      final response = await http.get(
        Uri.parse('$url/health'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));
      
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Connection test failed for $url: $e');
      }
      return false;
    }
  }

  /// 模拟延迟
  static Future<void> _sleep(int ms) async {
    await Future.delayed(Duration(milliseconds: ms));
  }

  /// API 请求
  static Future<dynamic> _apiRequest(String path, {String method = 'GET', Map<String, dynamic>? body}) async {
    await initialize();

    if (_useMock) {
      await _sleep(600);
      return _mockHandler(path, method, body);
    }

    try {
      final url = Uri.parse('$_serverUrl$path');
      http.Response response;

      if (method == 'GET') {
        response = await http.get(url, headers: {'Content-Type': 'application/json'});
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
      throw Exception('无法连接至指定的服务器。请检查地址是否正确，或开启"演示模式"直接体验。');
    }
  }

  /// Mock 数据处理
  static Future<dynamic> _mockHandler(String path, String method, Map<String, dynamic>? body) async {
    final prefs = await SharedPreferences.getInstance();
    
    // 获取 Mock 数据
    final usersJson = prefs.getString('MOCK_CLOUD_USERS') ?? '[]';
    final vaultsJson = prefs.getString('MOCK_CLOUD_VAULTS') ?? '{}';
    
    List<dynamic> users = jsonDecode(usersJson);
    Map<String, dynamic> vaults = jsonDecode(vaultsJson);

    // 处理不同的 API 路径
    if (path.startsWith('/auth/user')) {
      final uri = Uri.parse('http://x.com$path');
      final username = uri.queryParameters['username'];
      final user = users.firstWhere(
        (u) => u['username'] == username,
        orElse: () => null,
      );
      return user;
    }

    if (path == '/auth/register') {
      final user = body!;
      final exists = users.any((u) => u['username'] == user['username']);
      if (exists) {
        throw Exception('该账号名已被占用');
      }
      users.add(user);
      await prefs.setString('MOCK_CLOUD_USERS', jsonEncode(users));
      return {'success': true};
    }

    if (path.startsWith('/vault?')) {
      final uri = Uri.parse('http://x.com$path');
      final username = uri.queryParameters['username'];
      return vaults[username];
    }

    if (path == '/vault/save') {
      final username = body!['username'];
      final vault = Map<String, dynamic>.from(body);
      vault.remove('username');
      vaults[username] = vault;
      await prefs.setString('MOCK_CLOUD_VAULTS', jsonEncode(vaults));
      return {'success': true};
    }

    return null;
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
}

/// HTTP Response 扩展
extension on http.Response {
  bool get ok => statusCode >= 200 && statusCode < 300;
}
