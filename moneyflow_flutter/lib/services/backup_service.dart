import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';

// 条件导入 Web 特定实现
import 'backup_service_web.dart'
    if (dart.library.io) 'backup_service_stub.dart';

/// 备份和恢复服务
/// 支持导出和导入明文 JSON 格式的数据
class BackupService {
  /// 创建备份数据
  static Map<String, dynamic> createBackupData({
    required List<Account> accounts,
    required List<Transaction> transactions,
    String? username,
    List<String>? expenseCategories,
    List<String>? incomeCategories,
    List<String>? accountColors,
  }) {
    return {
      'version': '1.0.0',
      'appName': 'MoneyFlow',
      'exportTime': DateTime.now().toIso8601String(),
      'username': username,
      'data': {
        'accounts': accounts.map((a) => a.toJson()).toList(),
        'transactions': transactions.map((t) => t.toJson()).toList(),
        'expenseCategories': expenseCategories,
        'incomeCategories': incomeCategories,
        'accountColors': accountColors,
      },
      'statistics': {
        'accountCount': accounts.length,
        'transactionCount': transactions.length,
        'totalBalance': accounts
            .where((account) => account.includeInTotal)
            .fold<double>(0, (sum, acc) => sum + acc.balance),
      },
    };
  }

  /// 解析备份数据
  static BackupData parseBackupData(Map<String, dynamic> json) {
    try {
      final data = json['data'] as Map<String, dynamic>;

      final accounts = (data['accounts'] as List)
          .map((a) => Account.fromJson(a as Map<String, dynamic>))
          .toList();

      final transactions = (data['transactions'] as List)
          .map((t) => Transaction.fromJson(t as Map<String, dynamic>))
          .toList();

      // 解析自定义设置
      List<String>? expenseCategories;
      List<String>? incomeCategories;
      List<String>? accountColors;

      if (data['expenseCategories'] != null) {
        expenseCategories = List<String>.from(data['expenseCategories']);
      }
      if (data['incomeCategories'] != null) {
        incomeCategories = List<String>.from(data['incomeCategories']);
      }
      if (data['accountColors'] != null) {
        accountColors = List<String>.from(data['accountColors']);
      }

      return BackupData(
        version: json['version'] as String? ?? '1.0.0',
        appName: json['appName'] as String? ?? 'MoneyFlow',
        exportTime: DateTime.parse(json['exportTime'] as String),
        username: json['username'] as String?,
        accounts: accounts,
        transactions: transactions,
        statistics: json['statistics'] as Map<String, dynamic>?,
        expenseCategories: expenseCategories,
        incomeCategories: incomeCategories,
        accountColors: accountColors,
      );
    } catch (e) {
      throw BackupException('备份文件格式错误: $e');
    }
  }

  /// 导出备份到文件
  static Future<String> exportToFile({
    required List<Account> accounts,
    required List<Transaction> transactions,
    String? username,
    List<String>? expenseCategories,
    List<String>? incomeCategories,
    List<String>? accountColors,
  }) async {
    try {
      final backupData = createBackupData(
        accounts: accounts,
        transactions: transactions,
        username: username,
        expenseCategories: expenseCategories,
        incomeCategories: incomeCategories,
        accountColors: accountColors,
      );

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      final timestamp =
          DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final filename = 'moneyflow_backup_$timestamp.json';

      if (kIsWeb) {
        // Web 平台：使用浏览器下载
        return await _exportForWeb(jsonString, filename);
      } else if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        // 移动平台：使用分享功能
        return await _exportForMobile(jsonString, filename);
      } else if (!kIsWeb &&
          (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        // 桌面平台：保存到用户选择的位置
        return await _exportForDesktop(jsonString, filename);
      } else {
        // 未知平台，尝试使用文件选择器
        return await _exportForDesktop(jsonString, filename);
      }
    } catch (e) {
      throw BackupException('导出失败: $e');
    }
  }

  /// Web 平台导出
  static Future<String> _exportForWeb(String content, String filename) async {
    return await BackupServiceWeb.exportForWeb(content, filename);
  }

  /// 移动平台导出
  static Future<String> _exportForMobile(
      String content, String filename) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename');
    await file.writeAsString(content);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'MoneyFlow 数据备份文件',
      subject: 'MoneyFlow 备份',
    );

    return file.path;
  }

  /// 桌面平台导出
  static Future<String> _exportForDesktop(
      String content, String filename) async {
    final result = await FilePicker.platform.saveFile(
      dialogTitle: '保存备份文件',
      fileName: filename,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result == null) {
      throw BackupException('用户取消了保存操作');
    }

    final file = File(result);
    await file.writeAsString(content);
    return result;
  }

  /// 从文件导入备份
  static Future<BackupData> importFromFile() async {
    try {
      if (kIsWeb) {
        return await _importForWeb();
      } else {
        return await _importForMobileAndDesktop();
      }
    } catch (e) {
      throw BackupException('导入失败: $e');
    }
  }

  /// Web 平台导入
  static Future<BackupData> _importForWeb() async {
    final content = await BackupServiceWeb.importForWeb();
    final json = jsonDecode(content) as Map<String, dynamic>;
    return parseBackupData(json);
  }

  /// 移动和桌面平台导入
  static Future<BackupData> _importForMobileAndDesktop() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) {
      throw BackupException('未选择文件');
    }

    final file = result.files.first;
    String content;

    if (file.bytes != null) {
      // 使用字节数据（Web 和某些移动平台）
      content = utf8.decode(file.bytes!);
    } else if (file.path != null) {
      // 使用文件路径（桌面和大部分移动平台）
      final fileObj = File(file.path!);
      content = await fileObj.readAsString();
    } else {
      throw BackupException('无法读取文件内容');
    }

    final json = jsonDecode(content) as Map<String, dynamic>;
    return parseBackupData(json);
  }

  /// 验证备份文件
  static bool validateBackupFile(Map<String, dynamic> json) {
    try {
      // 检查必需字段
      if (!json.containsKey('data')) return false;
      if (!json.containsKey('version')) return false;
      if (!json.containsKey('appName')) return false;

      final data = json['data'] as Map<String, dynamic>;
      if (!data.containsKey('accounts')) return false;
      if (!data.containsKey('transactions')) return false;

      // 检查数据类型
      if (data['accounts'] is! List) return false;
      if (data['transactions'] is! List) return false;

      return true;
    } catch (e) {
      return false;
    }
  }

  /// 创建示例备份数据（用于测试）
  static Map<String, dynamic> createSampleBackup() {
    final sampleAccounts = [
      Account(
        id: 'sample_1',
        name: '现金',
        type: 'cash',
        balance: 1000.0,
        color: '#4CAF50',
      ),
      Account(
        id: 'sample_2',
        name: '银行卡',
        type: 'bank',
        balance: 5000.0,
        color: '#2196F3',
      ),
    ];

    final sampleTransactions = [
      Transaction(
        id: 'tx_1',
        accountId: 'sample_1',
        type: TransactionType.expense,
        amount: 50.0,
        category: '餐饮',
        date: DateTime.now().subtract(const Duration(days: 1)),
        note: '午餐',
      ),
      Transaction(
        id: 'tx_2',
        accountId: 'sample_2',
        type: TransactionType.income,
        amount: 3000.0,
        category: '工资',
        date: DateTime.now().subtract(const Duration(days: 7)),
        note: '月薪',
      ),
    ];

    return createBackupData(
      accounts: sampleAccounts,
      transactions: sampleTransactions,
      username: 'sample_user',
    );
  }
}

/// 备份数据模型
class BackupData {
  final String version;
  final String appName;
  final DateTime exportTime;
  final String? username;
  final List<Account> accounts;
  final List<Transaction> transactions;
  final Map<String, dynamic>? statistics;
  final List<String>? expenseCategories;
  final List<String>? incomeCategories;
  final List<String>? accountColors;

  BackupData({
    required this.version,
    required this.appName,
    required this.exportTime,
    this.username,
    required this.accounts,
    required this.transactions,
    this.statistics,
    this.expenseCategories,
    this.incomeCategories,
    this.accountColors,
  });

  /// 获取统计信息
  Map<String, dynamic> getStatistics() {
    return statistics ??
        {
          'accountCount': accounts.length,
          'transactionCount': transactions.length,
          'totalBalance': accounts
              .where((account) => account.includeInTotal)
              .fold<double>(0, (sum, acc) => sum + acc.balance),
        };
  }

  /// 检查数据完整性
  bool isValid() {
    try {
      // 检查账户 ID 唯一性
      final accountIds = accounts.map((a) => a.id).toSet();
      if (accountIds.length != accounts.length) return false;

      // 检查交易引用的账户是否存在
      for (final tx in transactions) {
        if (!accountIds.contains(tx.accountId)) return false;
        if (tx.toAccountId != null && !accountIds.contains(tx.toAccountId)) {
          return false;
        }
      }

      return true;
    } catch (e) {
      return false;
    }
  }
}

/// 备份异常
class BackupException implements Exception {
  final String message;
  BackupException(this.message);

  @override
  String toString() => 'BackupException: $message';
}
