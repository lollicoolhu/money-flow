import 'dart:convert';
import 'dart:html' as html;
import 'dart:async';

/// Web 平台特定的备份服务实现
class BackupServiceWeb {
  
  /// Web 平台导出文件
  static Future<String> exportForWeb(String content, String filename) async {
    try {
      // 创建 Blob 对象
      final bytes = utf8.encode(content);
      final blob = html.Blob([bytes], 'application/json');
      
      // 创建下载链接
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', filename)
        ..style.display = 'none';
      
      // 添加到 DOM 并触发下载
      html.document.body?.children.add(anchor);
      anchor.click();
      
      // 延迟清理，确保下载开始
      Timer(const Duration(milliseconds: 100), () {
        html.document.body?.children.remove(anchor);
        html.Url.revokeObjectUrl(url);
      });
      
      return filename;
    } catch (e) {
      throw Exception('Web 导出失败: $e');
    }
  }
  
  /// Web 平台导入文件
  static Future<String> importForWeb() async {
    final completer = Completer<String>();
    
    try {
      // 创建文件输入元素
      final input = html.FileUploadInputElement()
        ..accept = '.json,application/json'
        ..multiple = false;
      
      // 监听文件选择事件
      input.onChange.listen((event) async {
        try {
          if (input.files?.isEmpty ?? true) {
            completer.completeError(Exception('未选择文件'));
            return;
          }
          
          final file = input.files!.first;
          
          // 检查文件类型
          if (!file.name.toLowerCase().endsWith('.json')) {
            completer.completeError(Exception('请选择 JSON 格式的备份文件'));
            return;
          }
          
          // 读取文件内容
          final reader = html.FileReader();
          
          reader.onLoad.listen((event) {
            try {
              final content = reader.result as String;
              if (!completer.isCompleted) {
                completer.complete(content);
              }
            } catch (e) {
              if (!completer.isCompleted) {
                completer.completeError(Exception('文件读取失败: $e'));
              }
            }
          });
          
          reader.onError.listen((event) {
            if (!completer.isCompleted) {
              completer.completeError(Exception('文件读取错误'));
            }
          });
          
          reader.readAsText(file);
        } catch (e) {
          if (!completer.isCompleted) {
            completer.completeError(Exception('文件处理失败: $e'));
          }
        }
      });
      
      // 触发文件选择对话框
      input.click();
      
      // 设置超时
      Timer(const Duration(minutes: 2), () {
        if (!completer.isCompleted) {
          completer.completeError(Exception('文件选择超时，请重试'));
        }
      });
      
      return await completer.future;
    } catch (e) {
      throw Exception('Web 导入失败: $e');
    }
  }
}