import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';

class AppProvider with ChangeNotifier {
  User? _currentUser;
  String? _sessionKey;
  List<Account> _accounts = [];
  List<Transaction> _transactions = [];
  List<String> _expenseCategories = [];
  List<String> _incomeCategories = [];
  List<String> _accountColors = [];
  bool _isDataLoaded = false;
  String _dbStatus = 'connected';
  bool _hideAmounts = false;

  // Theme settings: 'wise' or 'airbnb'
  String _appThemeMode = 'wise';
  // Brightness: 'light', 'dark', or 'system'
  String _appBrightness = 'system';

  User? get currentUser => _currentUser;
  List<Account> get accounts => _accounts;
  List<Transaction> get transactions => _transactions;
  List<String> get expenseCategories => _expenseCategories;
  List<String> get incomeCategories => _incomeCategories;
  List<String> get accountColors => _accountColors;
  bool get isDataLoaded => _isDataLoaded;
  String get dbStatus => _dbStatus;
  bool get hideAmounts => _hideAmounts;
  String get appThemeMode => _appThemeMode;
  String get appBrightness => _appBrightness;

  void toggleHideAmounts() async {
    _hideAmounts = !_hideAmounts;
    notifyListeners();
    // 持久化到本地
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('MF_HIDE_AMOUNTS', _hideAmounts);
  }

  // 加载隐藏金额设置
  Future<void> _loadHideAmountsSetting() async {
    final prefs = await SharedPreferences.getInstance();
    _hideAmounts = prefs.getBool('MF_HIDE_AMOUNTS') ?? false;
  }

  // ==================== 主题设置管理 ====================

  /// 设置主题模式 (wise / airbnb / premium)
  Future<void> setThemeMode(String mode) async {
    if (mode != 'wise' && mode != 'airbnb' && mode != 'premium') return;
    _appThemeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('MF_THEME_MODE', mode);
  }

  /// 设置亮度模式 (light / dark / system)
  Future<void> setBrightness(String brightness) async {
    if (brightness != 'light' && brightness != 'dark' && brightness != 'system') return;
    _appBrightness = brightness;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('MF_BRIGHTNESS', brightness);
  }

  /// 加载主题设置
  Future<void> _loadThemeSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _appThemeMode = prefs.getString('MF_THEME_MODE') ?? 'wise';
    _appBrightness = prefs.getString('MF_BRIGHTNESS') ?? 'system';
  }

  /// 初始化并尝试自动登录
  Future<bool> tryAutoLogin() async {
    // 先加载本地设置
    await _loadHideAmountsSetting();
    await _loadThemeSettings();
    await DatabaseService.initialize();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('MF_USERNAME');
      final sessionKey = prefs.getString('MF_SESSION_KEY');

      if (username == null || sessionKey == null) {
        return false;
      }

      // 本地模式特殊处理
      if (DatabaseService.isMock && username == 'local_user') {
        const fixedSalt = 'bG9jYWxfbW9kZV9zYWx0'; // base64 of 'local_mode_salt'
        final localUser = User(username: 'local_user', salt: fixedSalt);
        final key = await EncryptionService.deriveKey('local_password', fixedSalt);
        await login(localUser, key);
        return true;
      }

      // 服务器模式：查找用户
      final user = await DatabaseService.findUser(username);
      if (user == null) {
        // 用户不存在，清除本地数据
        await clearAutoLogin();
        return false;
      }

      // 尝试使用保存的密钥登录
      await login(user, sessionKey);
      return true;
    } catch (e) {
      debugPrint('Auto login failed: $e');
      return false;
    }
  }

  /// 清除自动登录信息
  Future<void> clearAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('MF_USERNAME');
    await prefs.remove('MF_SESSION_KEY');
  }

  Future<void> login(User user, String key) async {
    try {
      _dbStatus = 'syncing';
      notifyListeners();

      _currentUser = user;
      _sessionKey = key;

      // 保存登录信息以便自动登录
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('MF_USERNAME', user.username);
      await prefs.setString('MF_SESSION_KEY', key);

      final cloudVault = await DatabaseService.getVault(user.username);

      if (cloudVault != null) {
        final decrypted = await EncryptionService.decrypt(
          {'iv': cloudVault['iv'], 'data': cloudVault['data']},
          key,
        );
        _accounts = (decrypted['accounts'] as List)
            .map((a) => Account.fromJson(a))
            .toList();
        _transactions = (decrypted['transactions'] as List)
            .map((t) => Transaction.fromJson(t))
            .toList();
        // 加载自定义设置
        if (decrypted['expenseCategories'] != null) {
          _expenseCategories = List<String>.from(decrypted['expenseCategories']);
          await SettingsService.setExpenseCategories(_expenseCategories);
        } else {
          _expenseCategories = await SettingsService.getExpenseCategories(includeSystem: true);
        }
        if (decrypted['incomeCategories'] != null) {
          _incomeCategories = List<String>.from(decrypted['incomeCategories']);
          await SettingsService.setIncomeCategories(_incomeCategories);
        } else {
          _incomeCategories = await SettingsService.getIncomeCategories(includeSystem: true);
        }
        if (decrypted['accountColors'] != null) {
          _accountColors = List<String>.from(decrypted['accountColors']);
          await SettingsService.setAccountColors(_accountColors);
        } else {
          _accountColors = await SettingsService.getAccountColors();
        }
      } else {
        // 新用户，加载默认设置
        _expenseCategories = await SettingsService.getExpenseCategories(includeSystem: true);
        _incomeCategories = await SettingsService.getIncomeCategories(includeSystem: true);
        _accountColors = await SettingsService.getAccountColors();
      }

      _isDataLoaded = true;
      _dbStatus = 'connected';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> saveData() async {
    if (_currentUser == null || _sessionKey == null) return;

    try {
      _dbStatus = 'syncing';
      notifyListeners();

      final data = {
        'accounts': _accounts.map((a) => a.toJson()).toList(),
        'transactions': _transactions.map((t) => t.toJson()).toList(),
        'expenseCategories': _expenseCategories,
        'incomeCategories': _incomeCategories,
        'accountColors': _accountColors,
      };

      final encrypted = await EncryptionService.encrypt(data, _sessionKey!);
      await DatabaseService.saveVault(_currentUser!.username, encrypted);

      _dbStatus = 'connected';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
    }
  }

  void addAccount(Account account) {
    _accounts.add(account);
    notifyListeners();
    saveData();
  }

  void updateAccount(String id, Map<String, dynamic> fields) {
    final index = _accounts.indexWhere((a) => a.id == id);
    if (index != -1) {
      final acc = _accounts[index];
      _accounts[index] = Account(
        id: acc.id,
        name: fields['name'] ?? acc.name,
        type: fields['type'] ?? acc.type,
        balance: fields['balance'] ?? acc.balance,
        recordedBalance: fields['recordedBalance'] ?? acc.recordedBalance,
        color: fields['color'] ?? acc.color,
      );
      notifyListeners();
      saveData();
    }
  }

  void deleteAccount(String id) {
    _accounts.removeWhere((a) => a.id == id);
    _transactions.removeWhere((t) => t.accountId == id || t.toAccountId == id);
    notifyListeners();
    saveData();
  }

  void addTransaction(Transaction tx) {
    _transactions.insert(0, tx);
    
    // Update account balances
    for (var i = 0; i < _accounts.length; i++) {
      var acc = _accounts[i];
      var balance = acc.balance;

      if (acc.id == tx.accountId) {
        if (tx.type == TransactionType.expense) {
          balance -= tx.amount;
        } else if (tx.type == TransactionType.income) {
          balance += tx.amount;
        } else if (tx.type == TransactionType.transfer) {
          balance -= tx.amount;
        }
      }

      if (tx.type == TransactionType.transfer && acc.id == tx.toAccountId) {
        balance += tx.amount;
      }

      _accounts[i] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: double.parse(balance.toStringAsFixed(2)),
        recordedBalance: acc.recordedBalance,
        color: acc.color,
      );
    }

    notifyListeners();
    saveData();
  }

  void deleteTransaction(String txId) {
    final tx = _transactions.firstWhere((t) => t.id == txId);
    
    // Reverse balance changes
    for (var i = 0; i < _accounts.length; i++) {
      var acc = _accounts[i];
      var balance = acc.balance;

      if (acc.id == tx.accountId) {
        if (tx.type == TransactionType.expense) {
          balance += tx.amount;
        } else if (tx.type == TransactionType.income) {
          balance -= tx.amount;
        } else if (tx.type == TransactionType.transfer) {
          balance += tx.amount;
        }
      }

      if (tx.type == TransactionType.transfer && acc.id == tx.toAccountId) {
        balance -= tx.amount;
      }

      _accounts[i] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: double.parse(balance.toStringAsFixed(2)),
        recordedBalance: acc.recordedBalance,
        color: acc.color,
      );
    }

    _transactions.removeWhere((t) => t.id == txId);
    notifyListeners();
    saveData();
  }

  void updateTransaction(String txId, Map<String, dynamic> updates) {
    // 先删除旧交易（恢复余额）
    final oldTx = _transactions.firstWhere((t) => t.id == txId);
    
    // Reverse old balance changes
    for (var i = 0; i < _accounts.length; i++) {
      var acc = _accounts[i];
      var balance = acc.balance;

      if (acc.id == oldTx.accountId) {
        if (oldTx.type == TransactionType.expense) {
          balance += oldTx.amount;
        } else if (oldTx.type == TransactionType.income) {
          balance -= oldTx.amount;
        } else if (oldTx.type == TransactionType.transfer) {
          balance += oldTx.amount;
        }
      }

      if (oldTx.type == TransactionType.transfer && acc.id == oldTx.toAccountId) {
        balance -= oldTx.amount;
      }

      _accounts[i] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: double.parse(balance.toStringAsFixed(2)),
        recordedBalance: acc.recordedBalance,
        color: acc.color,
      );
    }

    // 移除旧交易
    _transactions.removeWhere((t) => t.id == txId);

    // 创建新交易
    final typeStr = updates['type'] as String;
    final newType = typeStr == 'income' 
        ? TransactionType.income 
        : typeStr == 'expense' 
            ? TransactionType.expense 
            : TransactionType.transfer;

    final newTx = Transaction(
      id: txId,
      accountId: updates['accountId'] as String,
      toAccountId: updates['toAccountId'] as String?,
      type: newType,
      amount: updates['amount'] as double,
      category: updates['category'] as String,
      date: DateTime.parse(updates['date'] as String),
      note: updates['note'] as String,
    );

    // 添加新交易（应用新余额）
    _transactions.insert(0, newTx);
    
    for (var i = 0; i < _accounts.length; i++) {
      var acc = _accounts[i];
      var balance = acc.balance;

      if (acc.id == newTx.accountId) {
        if (newTx.type == TransactionType.expense) {
          balance -= newTx.amount;
        } else if (newTx.type == TransactionType.income) {
          balance += newTx.amount;
        } else if (newTx.type == TransactionType.transfer) {
          balance -= newTx.amount;
        }
      }

      if (newTx.type == TransactionType.transfer && acc.id == newTx.toAccountId) {
        balance += newTx.amount;
      }

      _accounts[i] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: double.parse(balance.toStringAsFixed(2)),
        recordedBalance: acc.recordedBalance,
        color: acc.color,
      );
    }

    notifyListeners();
    saveData();
  }

  void recordBalance(String accountId, double newBalance) {
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index != -1) {
      final acc = _accounts[index];
      _accounts[index] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: acc.balance,
        recordedBalance: newBalance,
        color: acc.color,
      );
      notifyListeners();
      saveData();
    }
  }

  void settleAll(DateTime settlementDate) {
    final newTransactions = <Transaction>[];
    
    // 使用结算月份的最后一天作为交易日期
    final lastDayOfMonth = DateTime(settlementDate.year, settlementDate.month + 1, 0);
    
    for (var i = 0; i < _accounts.length; i++) {
      final acc = _accounts[i];
      if (acc.recordedBalance == null) continue;

      final diff = double.parse((acc.recordedBalance! - acc.balance).toStringAsFixed(2));
      if (diff != 0) {
        newTransactions.add(Transaction(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          accountId: acc.id,
          type: diff > 0 ? TransactionType.income : TransactionType.expense,
          amount: diff.abs(),
          category: diff > 0 ? '余额同步' : '坏账/差额调整',
          date: lastDayOfMonth,
          note: '系统自动修正',
        ));
      }

      _accounts[i] = Account(
        id: acc.id,
        name: acc.name,
        type: acc.type,
        balance: acc.recordedBalance!,
        recordedBalance: null,
        color: acc.color,
      );
    }

    _transactions.insertAll(0, newTransactions);
    notifyListeners();
    saveData();
  }

  Future<void> logout() async {
    await clearAutoLogin();
    _currentUser = null;
    _sessionKey = null;
    _accounts = [];
    _transactions = [];
    _expenseCategories = [];
    _incomeCategories = [];
    _accountColors = [];
    _isDataLoaded = false;
    notifyListeners();
  }

  // ==================== 设置管理 ====================

  /// 更新支出类别
  Future<void> updateExpenseCategories(List<String> categories) async {
    _expenseCategories = List.from(categories);
    await SettingsService.setExpenseCategories(categories);
    notifyListeners();
    saveData();
  }

  /// 更新收入类别
  Future<void> updateIncomeCategories(List<String> categories) async {
    _incomeCategories = List.from(categories);
    await SettingsService.setIncomeCategories(categories);
    notifyListeners();
    saveData();
  }

  /// 更新账户颜色
  Future<void> updateAccountColors(List<String> colors) async {
    _accountColors = List.from(colors);
    await SettingsService.setAccountColors(colors);
    notifyListeners();
    saveData();
  }

  /// 手动同步数据（从服务器拉取最新数据）
  Future<void> syncData() async {
    if (_currentUser == null || _sessionKey == null) return;
    if (DatabaseService.isMock) return; // 本地模式不需要同步

    try {
      _dbStatus = 'syncing';
      notifyListeners();

      final cloudVault = await DatabaseService.getVault(_currentUser!.username);

      if (cloudVault != null) {
        final decrypted = await EncryptionService.decrypt(
          {'iv': cloudVault['iv'], 'data': cloudVault['data']},
          _sessionKey!,
        );
        _accounts = (decrypted['accounts'] as List)
            .map((a) => Account.fromJson(a))
            .toList();
        _transactions = (decrypted['transactions'] as List)
            .map((t) => Transaction.fromJson(t))
            .toList();
        // 同步自定义设置
        if (decrypted['expenseCategories'] != null) {
          _expenseCategories = List<String>.from(decrypted['expenseCategories']);
          await SettingsService.setExpenseCategories(_expenseCategories);
        }
        if (decrypted['incomeCategories'] != null) {
          _incomeCategories = List<String>.from(decrypted['incomeCategories']);
          await SettingsService.setIncomeCategories(_incomeCategories);
        }
        if (decrypted['accountColors'] != null) {
          _accountColors = List<String>.from(decrypted['accountColors']);
          await SettingsService.setAccountColors(_accountColors);
        }
      }

      _dbStatus = 'connected';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
      rethrow;
    }
  }

  // ==================== 备份和恢复功能 ====================

  /// 导出数据到文件
  Future<String> exportBackup() async {
    if (!_isDataLoaded) {
      throw Exception('数据未加载，无法导出');
    }

    try {
      final filePath = await BackupService.exportToFile(
        accounts: _accounts,
        transactions: _transactions,
        username: _currentUser?.username,
        expenseCategories: _expenseCategories,
        incomeCategories: _incomeCategories,
        accountColors: _accountColors,
      );
      return filePath;
    } catch (e) {
      debugPrint('Export backup failed: $e');
      rethrow;
    }
  }

  /// 从文件导入数据
  Future<BackupData> importBackup() async {
    try {
      final backupData = await BackupService.importFromFile();
      
      if (!backupData.isValid()) {
        throw Exception('备份文件数据不完整或格式错误');
      }

      return backupData;
    } catch (e) {
      debugPrint('Import backup failed: $e');
      rethrow;
    }
  }

  /// 恢复数据（替换当前数据）
  Future<void> restoreFromBackup(BackupData backupData, {bool merge = false}) async {
    try {
      if (merge) {
        // 合并模式：保留现有数据，添加新数据
        await _mergeBackupData(backupData);
      } else {
        // 替换模式：完全替换现有数据
        await _replaceWithBackupData(backupData);
      }

      // 保存到云端
      await saveData();
      
      debugPrint('Data restored successfully');
    } catch (e) {
      debugPrint('Restore backup failed: $e');
      rethrow;
    }
  }

  /// 替换模式恢复
  Future<void> _replaceWithBackupData(BackupData backupData) async {
    _accounts = List.from(backupData.accounts);
    _transactions = List.from(backupData.transactions);
    // 恢复自定义设置
    if (backupData.expenseCategories != null) {
      _expenseCategories = List.from(backupData.expenseCategories!);
      await SettingsService.setExpenseCategories(_expenseCategories);
    }
    if (backupData.incomeCategories != null) {
      _incomeCategories = List.from(backupData.incomeCategories!);
      await SettingsService.setIncomeCategories(_incomeCategories);
    }
    if (backupData.accountColors != null) {
      _accountColors = List.from(backupData.accountColors!);
      await SettingsService.setAccountColors(_accountColors);
    }
    _isDataLoaded = true;
    notifyListeners();
  }

  /// 合并模式恢复
  Future<void> _mergeBackupData(BackupData backupData) async {
    // 合并账户（避免 ID 冲突）
    final existingAccountIds = _accounts.map((a) => a.id).toSet();
    final accountIdMap = <String, String>{}; // 旧ID -> 新ID 映射

    for (final account in backupData.accounts) {
      String newId = account.id;
      
      // 如果 ID 冲突，生成新 ID
      if (existingAccountIds.contains(account.id)) {
        newId = DateTime.now().millisecondsSinceEpoch.toString();
        accountIdMap[account.id] = newId;
      }

      _accounts.add(Account(
        id: newId,
        name: account.name,
        type: account.type,
        balance: account.balance,
        recordedBalance: account.recordedBalance,
        color: account.color,
      ));
      existingAccountIds.add(newId);
    }

    // 合并交易（更新账户 ID 引用）
    final existingTransactionIds = _transactions.map((t) => t.id).toSet();

    for (final transaction in backupData.transactions) {
      String newId = transaction.id;
      String newAccountId = accountIdMap[transaction.accountId] ?? transaction.accountId;
      String? newToAccountId = transaction.toAccountId != null 
          ? (accountIdMap[transaction.toAccountId!] ?? transaction.toAccountId)
          : null;

      // 如果交易 ID 冲突，生成新 ID
      if (existingTransactionIds.contains(transaction.id)) {
        newId = DateTime.now().millisecondsSinceEpoch.toString();
      }

      _transactions.add(Transaction(
        id: newId,
        accountId: newAccountId,
        toAccountId: newToAccountId,
        type: transaction.type,
        amount: transaction.amount,
        category: transaction.category,
        date: transaction.date,
        note: transaction.note,
      ));
      existingTransactionIds.add(newId);
    }

    // 按日期排序交易
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  /// 获取备份预览信息
  Map<String, dynamic> getBackupPreview() {
    return {
      'accountCount': _accounts.length,
      'transactionCount': _transactions.length,
      'totalBalance': _accounts.fold<double>(0, (sum, acc) => sum + acc.balance),
      'dateRange': _getDateRange(),
      'categories': _getCategories(),
    };
  }

  /// 获取交易日期范围
  Map<String, DateTime?> _getDateRange() {
    if (_transactions.isEmpty) {
      return {'earliest': null, 'latest': null};
    }

    final dates = _transactions.map((t) => t.date).toList()..sort();
    return {
      'earliest': dates.first,
      'latest': dates.last,
    };
  }

  /// 获取所有分类
  Set<String> _getCategories() {
    return _transactions.map((t) => t.category).toSet();
  }
}
