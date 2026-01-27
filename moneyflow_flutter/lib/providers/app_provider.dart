import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../models/user.dart';
import '../models/shared_group.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../services/shared_group_service.dart';

class AppProvider with ChangeNotifier {
  User? _currentUser;
  String? _sessionKey;
  List<Account> _accounts = [];
  List<Transaction> _transactions = [];
  bool _isDataLoaded = false;
  String _dbStatus = 'connected';
  
  // 虚拟账号相关
  String? _virtualPassword; // 解密后的虚拟账号密码
  SharedGroup? _sharedGroup; // 当前共享组信息

  User? get currentUser => _currentUser;
  List<Account> get accounts => _accounts;
  List<Transaction> get transactions => _transactions;
  bool get isDataLoaded => _isDataLoaded;
  String get dbStatus => _dbStatus;
  bool get isInSharedGroup => _currentUser?.isInSharedGroup ?? false;
  SharedGroup? get sharedGroup => _sharedGroup;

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

      // 检查用户是否在共享组中
      if (user.isInSharedGroup && user.sharedGroupId != null) {
        // === 共享组模式 ===
        debugPrint('=== LOGIN: SHARED GROUP MODE ===');
        debugPrint('User is in shared group: ${user.sharedGroupId}');
        debugPrint('User encryptedGroupCredentials exists: ${user.encryptedGroupCredentials != null}');
        
        // 1. 解密虚拟账号密码
        try {
          if (user.encryptedGroupCredentials == null) {
            throw Exception('Encrypted group credentials is null');
          }
          
          _virtualPassword = await SharedGroupService.decryptVirtualPassword(
            user.encryptedGroupCredentials!,
            key,
          );
          debugPrint('Virtual password decrypted successfully');
          
          // 2. 获取共享组信息
          final groupInfo = await SharedGroupService.getGroupInfo(user.sharedGroupId!);
          if (groupInfo != null) {
            _sharedGroup = SharedGroup.fromJson(groupInfo);
            debugPrint('Shared group info loaded: ${_sharedGroup!.members.length} members');
            debugPrint('Shared group members: ${_sharedGroup!.members}');
          } else {
            throw Exception('Failed to get group info');
          }
          
          // 3. 加载虚拟账号数据
          debugPrint('Loading virtual vault data...');
          final virtualData = await SharedGroupService.loadVirtualVaultData(
            groupId: user.sharedGroupId!,
            virtualPassword: _virtualPassword!,
            salt: _sharedGroup!.salt,
          );
          
          _accounts = (virtualData['accounts'] as List)
              .map((a) => Account.fromJson(a))
              .toList();
          _transactions = (virtualData['transactions'] as List)
              .map((t) => Transaction.fromJson(t))
              .toList();
          
          debugPrint('Loaded ${_accounts.length} accounts and ${_transactions.length} transactions from shared group');
          debugPrint('=== LOGIN: SHARED GROUP SETUP COMPLETE ===');
        } catch (e) {
          debugPrint('Failed to load shared group data: $e');
          debugPrint('Stack trace: ${StackTrace.current}');
          
          // 🔧 修复7: 改善共享组数据加载错误处理
          // 如果加载失败，尝试重新获取用户信息和共享组信息
          try {
            debugPrint('Attempting to recover shared group data...');
            
            // 重新获取用户信息
            final updatedUser = await DatabaseService.findUser(user.username);
            if (updatedUser != null && updatedUser.isInSharedGroup && updatedUser.sharedGroupId != null) {
              _currentUser = updatedUser;
              
              // 重新解密虚拟账号密码
              if (updatedUser.encryptedGroupCredentials != null) {
                _virtualPassword = await SharedGroupService.decryptVirtualPassword(
                  updatedUser.encryptedGroupCredentials!,
                  key,
                );
                debugPrint('Virtual password re-decrypted successfully');
                
                // 重新获取共享组信息
                final groupInfo = await SharedGroupService.getGroupInfo(updatedUser.sharedGroupId!);
                if (groupInfo != null) {
                  _sharedGroup = SharedGroup.fromJson(groupInfo);
                  debugPrint('Shared group info re-loaded: ${_sharedGroup!.members.length} members');
                  
                  // 重新尝试加载虚拟账号数据
                  final virtualData = await SharedGroupService.loadVirtualVaultData(
                    groupId: updatedUser.sharedGroupId!,
                    virtualPassword: _virtualPassword!,
                    salt: _sharedGroup!.salt,
                  );
                  
                  _accounts = (virtualData['accounts'] as List)
                      .map((a) => Account.fromJson(a))
                      .toList();
                  _transactions = (virtualData['transactions'] as List)
                      .map((t) => Transaction.fromJson(t))
                      .toList();
                  
                  debugPrint('Recovery successful: ${_accounts.length} accounts and ${_transactions.length} transactions');
                } else {
                  throw Exception('Failed to get group info during recovery');
                }
              } else {
                throw Exception('No encrypted group credentials during recovery');
              }
            } else {
              throw Exception('User not in shared group during recovery');
            }
          } catch (recoveryError) {
            debugPrint('Recovery failed: $recoveryError');
            // 如果恢复也失败，初始化为空数据
            _accounts = [];
            _transactions = [];
            _virtualPassword = null;
            _sharedGroup = null;
          }
        }
      } else {
        // === 个人模式（旧逻辑，保留兼容性）===
        debugPrint('=== LOGIN: PERSONAL MODE ===');
        debugPrint('User is in personal mode');
        debugPrint('isInSharedGroup: ${user.isInSharedGroup}');
        debugPrint('sharedGroupId: ${user.sharedGroupId}');

        // 加载当前用户的账户和交易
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
          debugPrint('Loaded ${_accounts.length} accounts and ${_transactions.length} transactions from personal vault');
        } else {
          debugPrint('No personal vault found, starting with empty data');
          _accounts = [];
          _transactions = [];
        }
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
    debugPrint('=== SaveData called ===');
    
    if (_currentUser == null || _sessionKey == null) {
      debugPrint('SaveData: User or session key is null');
      debugPrint('  _currentUser: ${_currentUser != null}');
      debugPrint('  _sessionKey: ${_sessionKey != null}');
      return;
    }

    try {
      _dbStatus = 'syncing';
      notifyListeners();

      debugPrint('SaveData: Checking shared group status...');
      debugPrint('  isInSharedGroup: ${_currentUser!.isInSharedGroup}');
      debugPrint('  sharedGroupId: ${_currentUser!.sharedGroupId}');
      debugPrint('  virtualPassword exists: ${_virtualPassword != null}');
      debugPrint('  sharedGroup exists: ${_sharedGroup != null}');
      
      if (_sharedGroup != null) {
        debugPrint('  sharedGroup members: ${_sharedGroup!.members}');
        debugPrint('  sharedGroup salt: ${_sharedGroup!.salt}');
      }

      // 检查是否在共享组中
      if (_currentUser!.isInSharedGroup && 
          _currentUser!.sharedGroupId != null && 
          _virtualPassword != null &&
          _sharedGroup != null) {
        // === 共享组模式：保存到虚拟账号 vault ===
        debugPrint('=== SHARED GROUP MODE ===');
        debugPrint('Saving data to shared group: ${_currentUser!.sharedGroupId}');
        debugPrint('Accounts: ${_accounts.length}, Transactions: ${_transactions.length}');
        debugPrint('Virtual password exists: ${_virtualPassword != null}');
        debugPrint('Shared group salt: ${_sharedGroup!.salt}');
        
        await SharedGroupService.saveVirtualVaultData(
          groupId: _currentUser!.sharedGroupId!,
          virtualPassword: _virtualPassword!,
          salt: _sharedGroup!.salt,
          accounts: _accounts,
          transactions: _transactions,
        );
        
        debugPrint('Data saved successfully to shared group');
      } else {
        // === 个人模式：保存到个人 vault（旧逻辑）===
        debugPrint('=== PERSONAL MODE ===');
        debugPrint('Saving data to personal vault');
        debugPrint('Reason for personal mode:');
        debugPrint('  isInSharedGroup: ${_currentUser!.isInSharedGroup}');
        debugPrint('  sharedGroupId: ${_currentUser!.sharedGroupId}');
        debugPrint('  virtualPassword: ${_virtualPassword != null}');
        debugPrint('  sharedGroup: ${_sharedGroup != null}');
        
        // 保存个人账户和交易到用户的 vault
        final data = {
          'accounts': _accounts.map((a) => a.toJson()).toList(),
          'transactions': _transactions.map((t) => t.toJson()).toList(),
        };

        final encrypted = await EncryptionService.encrypt(data, _sessionKey!);
        
        await DatabaseService.saveVault(_currentUser!.username, encrypted);
        debugPrint('Data saved to personal vault');
      }

      _dbStatus = 'connected';
      notifyListeners();
      debugPrint('=== SaveData completed ===');
    } catch (e) {
      debugPrint('SaveData error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      _dbStatus = 'error';
      notifyListeners();
    }
  }

  void addAccount(Account account) {
    debugPrint('Adding account: ${account.name} (${account.id})');
    debugPrint('Current user in shared group: ${_currentUser?.isInSharedGroup}');
    debugPrint('Shared group ID: ${_currentUser?.sharedGroupId}');
    debugPrint('Virtual password exists: ${_virtualPassword != null}');
    debugPrint('Shared group exists: ${_sharedGroup != null}');
    
    _accounts.add(account);
    notifyListeners();
    
    debugPrint('Account added, total accounts: ${_accounts.length}');
    debugPrint('Calling saveData...');
    
    // 🔧 修复4: 添加账户后通知其他共享组成员
    saveData().then((_) {
      if (_currentUser?.isInSharedGroup == true) {
        debugPrint('Account added in shared group, data saved successfully');
        // 在共享组模式下，数据已经保存到虚拟账号，其他成员刷新时会看到
      }
    }).catchError((error) {
      debugPrint('Failed to save account data: $error');
    });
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
        createdBy: acc.createdBy,
        createdAt: acc.createdAt,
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

      _accounts[i] = acc.copyWith(
        balance: double.parse(balance.toStringAsFixed(2)),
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

      _accounts[i] = acc.copyWith(
        balance: double.parse(balance.toStringAsFixed(2)),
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

      _accounts[i] = acc.copyWith(
        balance: double.parse(balance.toStringAsFixed(2)),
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
      createdBy: oldTx.createdBy, // 保留原创建者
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

      _accounts[i] = acc.copyWith(
        balance: double.parse(balance.toStringAsFixed(2)),
      );
    }

    notifyListeners();
    saveData();
  }

  void recordBalance(String accountId, double newBalance) {
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index != -1) {
      final acc = _accounts[index];
      _accounts[index] = acc.copyWith(
        recordedBalance: newBalance,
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
          createdBy: _currentUser?.username ?? 'system',
        ));
      }

      _accounts[i] = acc.copyWith(
        balance: acc.recordedBalance!,
        recordedBalance: null,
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
    _isDataLoaded = false;
    _virtualPassword = null;
    _sharedGroup = null;
    notifyListeners();
  }

  // ==================== 共享组相关方法 ====================

  /// 🔧 新增：刷新用户信息的辅助方法
  Future<void> _refreshUserInfo() async {
    if (_currentUser == null) return;
    
    try {
      final updatedUser = await DatabaseService.findUser(_currentUser!.username);
      if (updatedUser != null) {
        _currentUser = updatedUser;
        
        // 如果用户状态发生变化，重新加载共享组信息
        if (updatedUser.isInSharedGroup && updatedUser.sharedGroupId != null) {
          final groupInfo = await SharedGroupService.getGroupInfo(updatedUser.sharedGroupId!);
          if (groupInfo != null) {
            _sharedGroup = SharedGroup.fromJson(groupInfo);
            debugPrint('Refreshed shared group info: ${_sharedGroup!.members.length} members');
          }
        }
        
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to refresh user info: $e');
    }
  }

  /// 🔧 新增：强制刷新共享组数据
  Future<void> forceRefreshSharedData() async {
    if (_currentUser == null || _sessionKey == null) return;
    
    try {
      debugPrint('Force refreshing shared data...');
      debugPrint('Current user before refresh: ${_currentUser!.username}');
      debugPrint('Current isInSharedGroup before refresh: ${_currentUser!.isInSharedGroup}');
      
      // 重新获取用户信息
      final updatedUser = await DatabaseService.findUser(_currentUser!.username);
      if (updatedUser != null) {
        debugPrint('Updated user info received:');
        debugPrint('  username: ${updatedUser.username}');
        debugPrint('  isInSharedGroup: ${updatedUser.isInSharedGroup}');
        debugPrint('  sharedGroupId: ${updatedUser.sharedGroupId}');
        debugPrint('  encryptedGroupCredentials exists: ${updatedUser.encryptedGroupCredentials != null}');
        
        _currentUser = updatedUser;
        debugPrint('Current user updated successfully');
      } else {
        debugPrint('Failed to get updated user info');
      }
      
      // 如果在共享组中，重新加载所有共享组相关数据
      if (_currentUser!.isInSharedGroup && _currentUser!.sharedGroupId != null) {
        debugPrint('User is in shared group, reloading all shared data...');
        
        // 重新解密虚拟账号密码
        if (_currentUser!.encryptedGroupCredentials != null) {
          _virtualPassword = await SharedGroupService.decryptVirtualPassword(
            _currentUser!.encryptedGroupCredentials!,
            _sessionKey!,
          );
          debugPrint('Virtual password re-decrypted successfully');
        }
        
        // 重新获取共享组信息
        final groupInfo = await SharedGroupService.getGroupInfo(_currentUser!.sharedGroupId!);
        if (groupInfo != null) {
          _sharedGroup = SharedGroup.fromJson(groupInfo);
          debugPrint('Reloaded shared group info: ${_sharedGroup!.members.length} members');
          debugPrint('Shared group members: ${_sharedGroup!.members}');
        } else {
          debugPrint('Failed to get group info');
        }
        
        // 重新加载虚拟账号数据
        if (_virtualPassword != null && _sharedGroup != null) {
          final virtualData = await SharedGroupService.loadVirtualVaultData(
            groupId: _currentUser!.sharedGroupId!,
            virtualPassword: _virtualPassword!,
            salt: _sharedGroup!.salt,
          );
          
          _accounts = (virtualData['accounts'] as List)
              .map((a) => Account.fromJson(a))
              .toList();
          _transactions = (virtualData['transactions'] as List)
              .map((t) => Transaction.fromJson(t))
              .toList();
          
          debugPrint('Force refreshed: ${_accounts.length} accounts, ${_transactions.length} transactions');
        }
      } else {
        debugPrint('User is NOT in shared group after refresh');
        debugPrint('  isInSharedGroup: ${_currentUser!.isInSharedGroup}');
        debugPrint('  sharedGroupId: ${_currentUser!.sharedGroupId}');
      }
      
      debugPrint('Calling notifyListeners()...');
      notifyListeners();
      debugPrint('Force refresh completed');
    } catch (e) {
      debugPrint('Force refresh failed: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
    }
  }

  /// 发送共享邀请
  Future<String> sendSharedInvite(String inviteeUsername) async {
    if (_currentUser == null) {
      return '请先登录';
    }

    if (inviteeUsername.trim().isEmpty) {
      return '请输入用户名';
    }

    if (inviteeUsername == _currentUser!.username) {
      return '不能邀请自己';
    }

    try {
      // 检查用户是否存在
      final exists = await DatabaseService.checkUserExists(inviteeUsername);
      if (!exists) {
        return '用户不存在';
      }

      // 检查被邀请人是否已在共享组中
      final inviteeUser = await DatabaseService.findUser(inviteeUsername);
      if (inviteeUser?.isInSharedGroup == true) {
        return '该用户已在其他共享组中';
      }

      // 发送邀请
      await SharedGroupService.sendInvite(
        inviter: _currentUser!.username,
        invitee: inviteeUsername,
        existingGroupId: _currentUser!.sharedGroupId,
        virtualPassword: _virtualPassword, // 传递虚拟账号密码
      );

      // 🔧 修复1: 发送邀请后刷新用户状态
      await _refreshUserInfo();

      return ''; // 成功
    } catch (e) {
      debugPrint('Send shared invite failed: $e');
      return '发送邀请失败：${e.toString()}';
    }
  }

  /// 获取待处理邀请
  Future<List<PendingInvite>> getPendingInvites() async {
    if (_currentUser == null) return [];

    try {
      return await SharedGroupService.getPendingInvites(_currentUser!.username);
    } catch (e) {
      debugPrint('Get pending invites failed: $e');
      return [];
    }
  }

  /// 刷新数据（不重新登录）
  Future<void> refreshData() async {
    if (_currentUser == null || _sessionKey == null) {
      debugPrint('RefreshData: User or session key is null');
      return;
    }

    try {
      _dbStatus = 'syncing';
      notifyListeners();

      debugPrint('Refreshing data...');
      debugPrint('isInSharedGroup: ${_currentUser!.isInSharedGroup}');
      debugPrint('sharedGroupId: ${_currentUser!.sharedGroupId}');
      debugPrint('virtualPassword exists: ${_virtualPassword != null}');
      debugPrint('sharedGroup exists: ${_sharedGroup != null}');

      // 检查用户是否在共享组中
      if (_currentUser!.isInSharedGroup && 
          _currentUser!.sharedGroupId != null &&
          _virtualPassword != null &&
          _sharedGroup != null) {
        // === 共享组模式：重新加载虚拟账号数据 ===
        debugPrint('Refreshing shared group data...');
        
        final virtualData = await SharedGroupService.loadVirtualVaultData(
          groupId: _currentUser!.sharedGroupId!,
          virtualPassword: _virtualPassword!,
          salt: _sharedGroup!.salt,
        );
        
        _accounts = (virtualData['accounts'] as List)
            .map((a) => Account.fromJson(a))
            .toList();
        _transactions = (virtualData['transactions'] as List)
            .map((t) => Transaction.fromJson(t))
            .toList();
        
        debugPrint('Refreshed: ${_accounts.length} accounts, ${_transactions.length} transactions');
      } else {
        // === 个人模式：重新加载个人数据 ===
        debugPrint('Refreshing personal data...');
        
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
        }
      }

      _dbStatus = 'connected';
      notifyListeners();
      debugPrint('Refresh completed');
    } catch (e) {
      debugPrint('RefreshData error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      _dbStatus = 'error';
      notifyListeners();
    }
  }

  /// 接受共享邀请
  Future<String> acceptSharedInvite(String inviter) async {
    if (_currentUser == null || _sessionKey == null) {
      return '请先登录';
    }

    try {
      // 获取邀请人信息
      final inviterUser = await DatabaseService.findUser(inviter);
      if (inviterUser == null) {
        return '邀请人不存在';
      }

      // 检查是否是加入现有组
      final existingGroupId = inviterUser.sharedGroupId;

      // 发送邀请
      await SharedGroupService.acceptInvite(
        inviter: inviter,
        invitee: _currentUser!.username,
        inviterKey: _sessionKey!, // 这里实际上不会用到，因为会从服务器获取
        inviteeKey: _sessionKey!,
        inviterAccounts: [], // 邀请人的数据已在虚拟账号中
        inviterTransactions: [],
        inviteeAccounts: _accounts,
        inviteeTransactions: _transactions,
        existingGroupId: existingGroupId,
      );

      // 🔧 修复2: 接受邀请后完整重新登录以确保状态同步
      debugPrint('Invite accepted, performing full re-login...');
      
      // 重新获取用户信息并登录
      final updatedUser = await DatabaseService.findUser(_currentUser!.username);
      if (updatedUser != null) {
        await login(updatedUser, _sessionKey!);
        debugPrint('Full re-login completed after accepting invite');
      } else {
        return '无法获取更新后的用户信息';
      }

      return ''; // 成功
    } catch (e) {
      debugPrint('Accept shared invite failed: $e');
      return '接受邀请失败：${e.toString()}';
    }
  }

  /// 拒绝共享邀请
  Future<void> rejectSharedInvite(String inviter) async {
    if (_currentUser == null) return;

    try {
      await SharedGroupService.rejectInvite(
        inviter: inviter,
        invitee: _currentUser!.username,
      );
    } catch (e) {
      debugPrint('Reject shared invite failed: $e');
      rethrow;
    }
  }
}

