/// 非 Web 平台的 stub 实现
class BackupServiceWeb {
  static Future<String> exportForWeb(String content, String filename) async {
    throw UnimplementedError('Web 功能仅在 Web 平台可用');
  }
  
  static Future<String> importForWeb() async {
    throw UnimplementedError('Web 功能仅在 Web 平台可用');
  }
}