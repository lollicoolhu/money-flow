import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

/// 数据库服务：支持演示模式 (Mock) 和远程 API 模式
class DatabaseService {
  static const String _storageKeyMock = 'MF_USE_MOCK_MODE';
  static const String _storageKeyUrl = 'MF_SERVER_URL';
  static const String _defaultUrl = 'http://bwhpass.2010100.xyz:2086/api';
  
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
      } else if (method == 'DELETE') {
        response = await http.delete(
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
      // 确保新用户有 linkedUsers 字段
      if (!user.containsKey('linkedUsers')) {
        user['linkedUsers'] = [];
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

    // 检查用户是否存在
    if (path.startsWith('/users/check/')) {
      final username = path.split('/').last;
      final exists = users.any((u) => u['username'] == username);
      return {'exists': exists};
    }

    // 添加关联用户
    if (path == '/users/link' && method == 'POST') {
      final username = body!['username'];
      final linkedUsername = body['linkedUsername'];
      
      final userIndex = users.indexWhere((u) => u['username'] == username);
      final linkedUserIndex = users.indexWhere((u) => u['username'] == linkedUsername);
      
      if (userIndex == -1) {
        throw Exception('User not found');
      }
      if (linkedUserIndex == -1) {
        throw Exception('Linked user not found');
      }
      if (username == linkedUsername) {
        throw Exception('Cannot link to yourself');
      }
      
      // 确保两个用户都有 linkedUsers 字段
      if (!users[userIndex].containsKey('linkedUsers')) {
        users[userIndex]['linkedUsers'] = [];
      }
      if (!users[linkedUserIndex].containsKey('linkedUsers')) {
        users[linkedUserIndex]['linkedUsers'] = [];
      }
      
      // 检查是否已经关联
      final linkedList = List<String>.from(users[userIndex]['linkedUsers']);
      if (linkedList.contains(linkedUsername)) {
        throw Exception('Already linked');
      }
      
      // 双向添加关联
      users[userIndex]['linkedUsers'].add(linkedUsername);
      users[linkedUserIndex]['linkedUsers'].add(username);
      
      await prefs.setString('MOCK_CLOUD_USERS', jsonEncode(users));
      return {'success': true, 'message': 'Users linked successfully'};
    }

    // 获取关联用户列表
    if (path.contains('/linked')) {
      final username = path.split('/')[2];
      final userIndex = users.indexWhere((u) => u['username'] == username);
      if (userIndex == -1) {
        throw Exception('User not found');
      }
      if (!users[userIndex].containsKey('linkedUsers')) {
        users[userIndex]['linkedUsers'] = [];
      }
      return {'linkedUsers': users[userIndex]['linkedUsers']};
    }

    // 移除关联用户
    if (path == '/users/link' && method == 'DELETE') {
      final username = body!['username'];
      final linkedUsername = body['linkedUsername'];
      
      final userIndex = users.indexWhere((u) => u['username'] == username);
      final linkedUserIndex = users.indexWhere((u) => u['username'] == linkedUsername);
      
      if (userIndex != -1 && users[userIndex].containsKey('linkedUsers')) {
        users[userIndex]['linkedUsers'].remove(linkedUsername);
      }
      if (linkedUserIndex != -1 && users[linkedUserIndex].containsKey('linkedUsers')) {
        users[linkedUserIndex]['linkedUsers'].remove(username);
      }
      
      await prefs.setString('MOCK_CLOUD_USERS', jsonEncode(users));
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

  /// 检查用户是否存在
  static Future<bool> checkUserExists(String username) async {
    final result = await _apiRequest('/users/check/${Uri.encodeComponent(username)}');
    return result != null && result['exists'] == true;
  }

  /// 添加关联用户
  static Future<Map<String, dynamic>> linkUser(String username, String linkedUsername) async {
    final result = await _apiRequest('/users/link', method: 'POST', body: {
      'username': username,
      'linkedUsername': linkedUsername,
    });
    return result;
  }

  /// 获取关联用户列表
  static Future<List<String>> getLinkedUsers(String username) async {
    final result = await _apiRequest('/users/${Uri.encodeComponent(username)}/linked');
    if (result != null && result['linkedUsers'] != null) {
      return List<String>.from(result['linkedUsers']);
    }
    return [];
  }

  /// 移除关联用户
  static Future<void> unlinkUser(String username, String linkedUsername) async {
    await _apiRequest('/users/link', method: 'DELETE', body: {
      'username': username,
      'linkedUsername': linkedUsername,
    });
  }
}

/// HTTP Response 扩展
extension on http.Response {
  bool get ok => statusCode >= 200 && statusCode < 300;
}
