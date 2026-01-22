import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../services/gemini_service.dart';

class AppProvider with ChangeNotifier {
  User? _currentUser;
  String? _sessionKey;
  List<Account> _accounts = [];
  List<Transaction> _transactions = [];
  bool _isDataLoaded = false;
  String _aiInsight = '正在分析您的财务状况...';
  String _dbStatus = 'connected';

  User? get currentUser => _currentUser;
  List<Account> get accounts => _accounts;
  List<Transaction> get transactions => _transactions;
  bool get isDataLoaded => _isDataLoaded;
  String get aiInsight => _aiInsight;
  String get dbStatus => _dbStatus;

  /// 初始化并尝试自动登录
  Future<bool> tryAutoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('MF_USERNAME');
      final sessionKey = prefs.getString('MF_SESSION_KEY');
      final geminiApiKey = prefs.getString('MF_GEMINI_KEY');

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
      await login(user, sessionKey, geminiApiKey);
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
    await prefs.remove('MF_GEMINI_KEY');
  }

  Future<void> login(User user, String key, String? geminiApiKey) async {
    try {
      _dbStatus = 'syncing';
      notifyListeners();

      _currentUser = user;
      _sessionKey = key;

      // 保存登录信息以便自动登录
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('MF_USERNAME', user.username);
      await prefs.setString('MF_SESSION_KEY', key);
      if (geminiApiKey != null && geminiApiKey.isNotEmpty) {
        await prefs.setString('MF_GEMINI_KEY', geminiApiKey);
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

      if (geminiApiKey != null && geminiApiKey.isNotEmpty) {
        _fetchAIInsights(geminiApiKey);
      }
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

  void settleAll() {
    final newTransactions = <Transaction>[];
    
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
          date: DateTime.now(),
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

  Future<void> _fetchAIInsights(String apiKey) async {
    final insight = await GeminiService.getFinancialInsights(
      _transactions,
      _accounts,
      apiKey,
    );
    _aiInsight = insight;
    notifyListeners();
  }

  Future<void> logout() async {
    await clearAutoLogin();
    _currentUser = null;
    _sessionKey = null;
    _accounts = [];
    _transactions = [];
    _isDataLoaded = false;
    notifyListeners();
  }
}
