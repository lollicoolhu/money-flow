import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';

/// 数据库服务：支持演示模式 (Mock) 和远程 API 模式
class DatabaseService {
  static const String _storageKeyMock = 'MF_USE_MOCK_MODE';
  static const String _storageKeyUrl = 'MF_SERVER_URL';

  // 服务器配置
  static const String _defaultServerUrl = 'https://iwallet.2010100.xyz/api';

  // 默认 URL
  static String get _defaultUrl =>
      kDebugMode && kIsWeb ? 'http://localhost:8080/api' : _defaultServerUrl;

  static bool _useMock = false;
  static String _serverUrl = _defaultUrl;
  static bool _initialized = false;

  /// 初始化服务
  static Future<void> initialize() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    _useMock = prefs.getBool(_storageKeyMock) ?? false;
    _serverUrl = _normalizeServerUrl(prefs.getString(_storageKeyUrl));
    await prefs.setString(_storageKeyUrl, _serverUrl);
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

  static String _normalizeServerUrl(String? url) {
    final serverUrl = url == null || url.isEmpty ? _defaultUrl : url;
    if (kDebugMode &&
        kIsWeb &&
        (serverUrl == _defaultServerUrl ||
            serverUrl == 'http://localhost:2096/api' ||
            serverUrl == 'http://127.0.0.1:2096/api')) {
      return 'http://localhost:8080/api';
    }
    return serverUrl;
  }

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
        'name': '默认服务器',
        'url': _defaultServerUrl,
        'description': 'HTTPS 直连，安全可靠'
      },
      {
        'name': '本地开发服务器',
        'url': kDebugMode && kIsWeb
            ? 'http://localhost:8080/api'
            : 'http://localhost:2096/api',
        'description': kDebugMode && kIsWeb ? '本地 Web 调试代理' : '本地开发环境'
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
  static Future<dynamic> _apiRequest(String path,
      {String method = 'GET', Map<String, dynamic>? body}) async {
    await initialize();

    if (_useMock) {
      await _sleep(600);
      return _mockHandler(path, method, body);
    }

    try {
      final url = Uri.parse('$_serverUrl$path');
      http.Response response;

      switch (method) {
        case 'GET':
          response = await http
              .get(url, headers: {'Content-Type': 'application/json'});
          break;
        case 'POST':
          response = await http.post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          );
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }

      if (!response.ok) {
        if (response.statusCode == 404 && path.contains('/user')) {
          return null;
        }
        if (response.statusCode == 409) {
          throw const VaultConflictException('远端数据已更新，请先同步后再保存。');
        }
        throw Exception('远程响应异常 (${response.statusCode})');
      }

      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } on VaultConflictException {
      rethrow;
    } catch (err) {
      throw Exception('无法连接至指定的服务器。请检查地址是否正确，或开启"演示模式"直接体验。');
    }
  }

  /// Mock 数据处理
  static Future<dynamic> _mockHandler(
      String path, String method, Map<String, dynamic>? body) async {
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
      final expectedVersion = body['expectedVersion'] as int?;
      final existing = vaults[username];
      final currentVersion =
          existing is Map<String, dynamic> && existing['version'] is int
              ? existing['version'] as int
              : 0;

      if (existing != null &&
          expectedVersion != null &&
          expectedVersion != currentVersion) {
        throw const VaultConflictException('远端数据已更新，请先同步后再保存。');
      }

      final vault = Map<String, dynamic>.from(body);
      vault.remove('username');
      vault.remove('expectedVersion');
      vault['version'] = currentVersion + 1;
      vault['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      vaults[username] = vault;
      await prefs.setString('MOCK_CLOUD_VAULTS', jsonEncode(vaults));
      return {
        'success': true,
        'version': vault['version'],
        'updatedAt': vault['updatedAt'],
      };
    }

    // ── 阶段二：记录级增量同步 ──────────────────────────────────

    if (path == '/sync/pull') {
      final username = body!['username'] as String;
      final since = (body['since'] as num?)?.toInt() ?? 0;
      const limit = 500;

      final recordsJson =
          prefs.getString('MOCK_SYNC_RECORDS_$username') ?? '[]';
      final List<dynamic> allRecords = jsonDecode(recordsJson);

      final filtered = allRecords
          .where((r) => ((r as Map)['seq'] as num).toInt() > since)
          .toList()
        ..sort((a, b) => ((a as Map)['seq'] as num)
            .toInt()
            .compareTo(((b as Map)['seq'] as num).toInt()));

      final hasMore = filtered.length > limit;
      final records = hasMore ? filtered.sublist(0, limit) : filtered;
      final cursor = records.isNotEmpty
          ? ((records.last as Map)['seq'] as num).toInt()
          : since;

      return {'records': records, 'cursor': cursor, 'hasMore': hasMore};
    }

    if (path == '/sync/push') {
      final username = body!['username'] as String;
      final changes = body['changes'] as List;

      final recordsJson =
          prefs.getString('MOCK_SYNC_RECORDS_$username') ?? '[]';
      final List<dynamic> allRecords = jsonDecode(recordsJson);
      final Map<String, dynamic> recordMap = {
        for (final r in allRecords) (r as Map)['record_id'] as String: r,
      };

      int lastSeq = prefs.getInt('MOCK_SYNC_SEQ_$username') ?? 0;
      final now = DateTime.now().toUtc().toIso8601String();
      final List<dynamic> applied = [];
      final List<dynamic> conflicts = [];

      // 第一遍：区分接受 vs 冲突
      final List<Map<String, dynamic>> toWrite = [];
      for (final change in changes) {
        final c = change as Map;
        final recordId = c['record_id'] as String;
        final existing = recordMap[recordId] as Map?;
        final currentVersion =
            existing != null ? (existing['version'] as num).toInt() : 0;
        final expectedVersion = (c['expectedVersion'] as num?)?.toInt() ?? 0;

        if (existing != null && expectedVersion != currentVersion) {
          conflicts.add({
            'record_id': recordId,
            'serverVersion': currentVersion,
            'server': Map<String, dynamic>.from(existing),
          });
        } else {
          toWrite.add(Map<String, dynamic>.from(c));
        }
      }

      // 分配 seq
      final seqStart = lastSeq + 1;
      lastSeq += toWrite.length;
      await prefs.setInt('MOCK_SYNC_SEQ_$username', lastSeq);

      // 写入接受的记录
      int seqI = seqStart;
      for (final change in toWrite) {
        final recordId = change['record_id'] as String;
        final existing = recordMap[recordId] as Map?;
        final currentVersion =
            existing != null ? (existing['version'] as num).toInt() : 0;
        final newVersion = currentVersion + 1;
        final seq = seqI++;

        recordMap[recordId] = {
          'record_id': recordId,
          'type': change['type'],
          'iv': change['iv'],
          'data': change['data'],
          'deleted': change['deleted'] ?? false,
          'version': newVersion,
          'seq': seq,
          'updated_at': now,
        };

        applied.add({'record_id': recordId, 'version': newVersion, 'seq': seq});
      }

      await prefs.setString('MOCK_SYNC_RECORDS_$username',
          jsonEncode(recordMap.values.toList()));

      return {'applied': applied, 'conflicts': conflicts, 'cursor': lastSeq};
    }

    return null;
  }

  /// 查找用户
  static Future<User?> findUser(String username) async {
    final result = await _apiRequest(
        '/auth/user?username=${Uri.encodeComponent(username)}');
    return result != null ? User.fromJson(result) : null;
  }

  /// 注册用户
  static Future<void> registerUser(User user) async {
    await _apiRequest('/auth/register', method: 'POST', body: user.toJson());
  }

  /// 获取保险库
  static Future<Map<String, dynamic>?> getVault(String username) async {
    final result =
        await _apiRequest('/vault?username=${Uri.encodeComponent(username)}');
    return result != null ? Map<String, dynamic>.from(result) : null;
  }

  /// 保存保险库
  static Future<VaultSaveResult> saveVault(
    String username,
    Map<String, String> vault, {
    int? expectedVersion,
  }) async {
    final result = await _apiRequest('/vault/save', method: 'POST', body: {
      'username': username,
      if (expectedVersion != null) 'expectedVersion': expectedVersion,
      ...vault,
    });
    return VaultSaveResult.fromJson(Map<String, dynamic>.from(result ?? {}));
  }

  // ── 阶段二：记录级增量同步 ──────────────────────────────────

  /// 增量拉取：返回 seq > since 之后的所有变更
  static Future<SyncPullResult> pullSync(String username, int since) async {
    final result = await _apiRequest('/sync/pull', method: 'POST', body: {
      'username': username,
      'since': since,
    });
    return SyncPullResult.fromJson(Map<String, dynamic>.from(result ?? {}));
  }

  /// 推送本地变更（逐条 CAS）
  static Future<SyncPushResult> pushSync(
      String username, List<SyncChange> changes) async {
    final result = await _apiRequest('/sync/push', method: 'POST', body: {
      'username': username,
      'changes': changes.map((c) => c.toJson()).toList(),
    });
    return SyncPushResult.fromJson(Map<String, dynamic>.from(result ?? {}));
  }
}

// ── HTTP 扩展 ──────────────────────────────────────────────

extension on http.Response {
  bool get ok => statusCode >= 200 && statusCode < 300;
}

// ── 旧 Vault 模型 ──────────────────────────────────────────

class VaultSaveResult {
  final int version;
  final String? updatedAt;

  const VaultSaveResult({required this.version, this.updatedAt});

  factory VaultSaveResult.fromJson(Map<String, dynamic> json) {
    return VaultSaveResult(
      version: json['version'] is int ? json['version'] as int : 0,
      updatedAt: json['updatedAt'] as String?,
    );
  }
}

class VaultConflictException implements Exception {
  final String message;
  const VaultConflictException(this.message);
  @override
  String toString() => message;
}

// ── 阶段二：同步模型 ───────────────────────────────────────

/// 服务器返回的单条同步记录
class SyncRecord {
  final String recordId;
  final String type;
  final String? iv;
  final String? data;
  final bool deleted;
  final int version;
  final int seq;
  final String? updatedAt;

  const SyncRecord({
    required this.recordId,
    required this.type,
    this.iv,
    this.data,
    this.deleted = false,
    required this.version,
    required this.seq,
    this.updatedAt,
  });

  factory SyncRecord.fromJson(Map<String, dynamic> json) => SyncRecord(
        recordId: json['record_id'] as String,
        type: json['type'] as String,
        iv: json['iv'] as String?,
        data: json['data'] as String?,
        deleted: json['deleted'] as bool? ?? false,
        version: (json['version'] as num).toInt(),
        seq: (json['seq'] as num).toInt(),
        updatedAt: json['updated_at'] as String?,
      );
}

/// 推送给服务器的单条变更
class SyncChange {
  final String recordId;
  final String type;
  final String? iv;
  final String? data;
  final bool deleted;
  final int expectedVersion;

  const SyncChange({
    required this.recordId,
    required this.type,
    this.iv,
    this.data,
    this.deleted = false,
    required this.expectedVersion,
  });

  Map<String, dynamic> toJson() => {
        'record_id': recordId,
        'type': type,
        if (iv != null) 'iv': iv,
        if (data != null) 'data': data,
        'deleted': deleted,
        'expectedVersion': expectedVersion,
      };
}

/// 拉取结果
class SyncPullResult {
  final List<SyncRecord> records;
  final int cursor;
  final bool hasMore;

  const SyncPullResult(
      {required this.records, required this.cursor, required this.hasMore});

  factory SyncPullResult.fromJson(Map<String, dynamic> json) => SyncPullResult(
        records: (json['records'] as List? ?? [])
            .map((r) => SyncRecord.fromJson(r as Map<String, dynamic>))
            .toList(),
        cursor: (json['cursor'] as num?)?.toInt() ?? 0,
        hasMore: json['hasMore'] as bool? ?? false,
      );
}

/// 单条推送成功结果
class SyncApplied {
  final String recordId;
  final int version;
  final int seq;

  const SyncApplied(
      {required this.recordId, required this.version, required this.seq});

  factory SyncApplied.fromJson(Map<String, dynamic> json) => SyncApplied(
        recordId: json['record_id'] as String,
        version: (json['version'] as num).toInt(),
        seq: (json['seq'] as num).toInt(),
      );
}

/// 单条冲突
class SyncConflict {
  final String recordId;
  final int serverVersion;
  final SyncRecord server;

  const SyncConflict(
      {required this.recordId,
      required this.serverVersion,
      required this.server});

  factory SyncConflict.fromJson(Map<String, dynamic> json) => SyncConflict(
        recordId: json['record_id'] as String,
        serverVersion: (json['serverVersion'] as num).toInt(),
        server:
            SyncRecord.fromJson(json['server'] as Map<String, dynamic>),
      );
}

/// 推送结果
class SyncPushResult {
  final List<SyncApplied> applied;
  final List<SyncConflict> conflicts;
  final int cursor;

  const SyncPushResult(
      {required this.applied,
      required this.conflicts,
      required this.cursor});

  factory SyncPushResult.fromJson(Map<String, dynamic> json) => SyncPushResult(
        applied: (json['applied'] as List? ?? [])
            .map((a) => SyncApplied.fromJson(a as Map<String, dynamic>))
            .toList(),
        conflicts: (json['conflicts'] as List? ?? [])
            .map((c) => SyncConflict.fromJson(c as Map<String, dynamic>))
            .toList(),
        cursor: (json['cursor'] as num?)?.toInt() ?? 0,
      );
}
