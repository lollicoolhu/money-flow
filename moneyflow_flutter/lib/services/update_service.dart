import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class UpdateInfo {
  final String version;
  final int buildNumber;
  final String? releaseNotes;
  final String? downloadUrl;
  final String? releaseUrl;

  UpdateInfo({
    required this.version,
    required this.buildNumber,
    this.releaseNotes,
    this.downloadUrl,
    this.releaseUrl,
  });
}

class UpdateService {
  // Zealot API 配置
  static const String _zealotBaseUrl = 'http://155.94.144.13';
  static const String _androidChannelKey = '2b46640d6ffcf86291ae06712b839981';
  static const String _windowsChannelKey = 'a93ba672951b0f9ed486ddac1b489967';

  /// 检查更新
  static Future<UpdateInfo?> checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 0;

      // 获取对应平台的 channel key
      String? channelKey;
      if (Platform.isAndroid) {
        channelKey = _androidChannelKey;
      } else if (Platform.isWindows) {
        channelKey = _windowsChannelKey;
      } else {
        // 其他平台暂不支持
        return null;
      }

      // 调用 Zealot API 获取最新版本
      final response = await http.get(
        Uri.parse('$_zealotBaseUrl/api/apps/latest?channel_key=$channelKey'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        debugPrint('Update check failed: ${response.statusCode}');
        return null;
      }

      final data = json.decode(response.body);
      
      // Zealot API 返回 releases 数组，取第一个（最新的）
      final releases = data['releases'] as List?;
      if (releases == null || releases.isEmpty) {
        debugPrint('No releases found');
        return null;
      }
      
      final latestRelease = releases[0];
      final latestVersion = latestRelease['release_version'] ?? '';
      final latestBuildStr = latestRelease['build_version'] ?? '0';
      final buildNumber = int.tryParse(latestBuildStr.toString()) ?? 0;

      // 比较版本
      if (_isNewerVersion(currentVersion, currentBuild, latestVersion, buildNumber)) {
        // 获取更新日志
        String? changelog;
        final changelogList = latestRelease['changelog'] as List?;
        if (changelogList != null && changelogList.isNotEmpty) {
          changelog = changelogList.map((c) => c['message'] ?? '').join('\n');
        } else {
          changelog = latestRelease['text_changelog'];
        }
        
        return UpdateInfo(
          version: latestVersion,
          buildNumber: buildNumber,
          releaseNotes: changelog,
          downloadUrl: latestRelease['install_url'],
          releaseUrl: null,
        );
      }

      return null;
    } catch (e) {
      debugPrint('Update check error: $e');
      return null;
    }
  }

  /// 比较版本号
  static bool _isNewerVersion(String currentVersion, int currentBuild, String latestVersion, int latestBuild) {
    // 先比较版本号
    final currentParts = currentVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final latestParts = latestVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    // 补齐长度
    while (currentParts.length < 3) currentParts.add(0);
    while (latestParts.length < 3) latestParts.add(0);

    for (int i = 0; i < 3; i++) {
      if (latestParts[i] > currentParts[i]) return true;
      if (latestParts[i] < currentParts[i]) return false;
    }

    // 版本号相同，比较 build number
    return latestBuild > currentBuild;
  }

  /// 获取当前版本信息
  static Future<String> getCurrentVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      return '${packageInfo.version}+${packageInfo.buildNumber}';
    } catch (e) {
      return '未知';
    }
  }

  /// 获取平台名称
  static String getPlatformName() {
    if (kIsWeb) return 'Web';
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isLinux) return 'Linux';
    return '未知';
  }
}
