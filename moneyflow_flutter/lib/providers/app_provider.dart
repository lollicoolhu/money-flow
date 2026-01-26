import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';

class AppProvider with ChangeNotifier {
  User? _currentUser;
  String? _sessionKey;
  List<Account> _accounts = [];
  List<Transaction> _transactions = [];
  List<String> _linkedUsers = [];
  bool _isDataLoaded = false;
  String _dbStatus = 'connected';

  User? get currentUser => _currentUser;
  List<Account> get accounts => _accounts;
  List<Transaction> get transactions => _transactions;
  List<String> get linkedUsers => _linkedUsers;
  bool get isDataLoaded => _isDataLoaded;
  String get dbStatus => _dbStatus;

  /// 初始化并尝试自动登录
  Future<bool> tryAutoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('MF_USERNAME');
      final sessionKey = prefs.getString('MF_SESSION_KEY');

      if (username == null || sessionKey == null) {
        return false;
      }

      // 查找用户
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

      // 加载关联用户列表
      try {
        _linkedUsers = await DatabaseService.getLinkedUsers(user.username);
      } catch (e) {
        debugPrint('Failed to load linked users: $e');
        _linkedUsers = [];
      }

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
        isShared: fields['isShared'] ?? acc.isShared,
        sharedWith: fields['sharedWith'] ?? acc.sharedWith,
        owner: acc.owner,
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
    _linkedUsers = [];
    _isDataLoaded = false;
    notifyListeners();
  }

  /// 检查用户是否存在
  Future<bool> checkUserExists(String username) async {
    try {
      return await DatabaseService.checkUserExists(username);
    } catch (e) {
      debugPrint('Check user exists failed: $e');
      return false;
    }
  }

  /// 添加关联用户
  Future<String> addLinkedUser(String linkedUsername) async {
    if (_currentUser == null) {
      return '请先登录';
    }

    if (linkedUsername.trim().isEmpty) {
      return '请输入用户名';
    }

    if (linkedUsername == _currentUser!.username) {
      return '不能关联自己';
    }

    if (_linkedUsers.contains(linkedUsername)) {
      return '已经关联过该用户';
    }

    try {
      // 检查用户是否存在
      final exists = await DatabaseService.checkUserExists(linkedUsername);
      if (!exists) {
        return '用户不存在';
      }

      // 添加关联
      await DatabaseService.linkUser(_currentUser!.username, linkedUsername);
      _linkedUsers.add(linkedUsername);
      notifyListeners();
      return '';
    } catch (e) {
      debugPrint('Add linked user failed: $e');
      return '添加失败：${e.toString()}';
    }
  }

  /// 移除关联用户
  Future<void> removeLinkedUser(String linkedUsername) async {
    if (_currentUser == null) return;

    try {
      await DatabaseService.unlinkUser(_currentUser!.username, linkedUsername);
      _linkedUsers.remove(linkedUsername);
      notifyListeners();
    } catch (e) {
      debugPrint('Remove linked user failed: $e');
      rethrow;
    }
  }

  /// 刷新关联用户列表
  Future<void> refreshLinkedUsers() async {
    if (_currentUser == null) return;

    try {
      _linkedUsers = await DatabaseService.getLinkedUsers(_currentUser!.username);
      notifyListeners();
    } catch (e) {
      debugPrint('Refresh linked users failed: $e');
    }
  }
}
