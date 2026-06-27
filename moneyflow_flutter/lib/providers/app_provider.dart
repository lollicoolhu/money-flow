import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';
import '../services/ledger_service.dart';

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
  int _vaultVersion = 0;
  String? _vaultUpdatedAt;

  // Theme settings: 'wise' or 'airbnb'
  String _appThemeMode = 'wise';
  // Brightness: 'light', 'dark', or 'system'
  String _appBrightness = 'system';

  // ── 阶段二：记录级同步状态 ──────────────────────────────────
  int _syncCursor = 0;                    // 上次拉取游标（seq）
  Map<String, int> _recordVersions = {};  // record_id → version（乐观锁）
  Set<String> _dirty = {};               // 待推送的 record_id
  Map<String, String> _tombstones = {};  // record_id → type（已删除需推墓碑）
  bool _isMigrated = false;              // blob→records 迁移完成标记
  Timer? _pushDebounce;
  bool _isPushing = false;               // 防止并发推送
  Timer? _migrationTimer;               // 迁移定时器，logout 时取消

  User? get currentUser => _currentUser;
  List<Account> get accounts => _accounts;
  List<Account> get ledgerAccounts =>
      _accounts.where((account) => account.includeInTotal).toList();
  List<Transaction> get transactions => _transactions;
  List<Transaction> get ledgerTransactions {
    final ledgerAccountIds =
        ledgerAccounts.map((account) => account.id).toSet();
    return _transactions.where((transaction) {
      if (transaction.type == TransactionType.transfer) {
        return ledgerAccountIds.contains(transaction.accountId) ||
            (transaction.toAccountId != null &&
                ledgerAccountIds.contains(transaction.toAccountId));
      }
      return ledgerAccountIds.contains(transaction.accountId);
    }).toList();
  }

  double get totalLedgerBalance =>
      ledgerAccounts.fold<double>(0, (sum, account) => sum + account.balance);
  List<String> get expenseCategories => _expenseCategories;
  List<String> get incomeCategories => _incomeCategories;
  List<String> get accountColors => _accountColors;
  bool get isDataLoaded => _isDataLoaded;
  String get dbStatus => _dbStatus;
  bool get hideAmounts => _hideAmounts;
  int get vaultVersion => _vaultVersion;
  String? get vaultUpdatedAt => _vaultUpdatedAt;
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
    if (brightness != 'light' &&
        brightness != 'dark' &&
        brightness != 'system') {
      return;
    }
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

  // ── 阶段二：同步状态持久化 ──────────────────────────────────

  Future<void> _loadSyncState() async {
    final username = _currentUser?.username ?? '';
    final prefs = await SharedPreferences.getInstance();
    _syncCursor = prefs.getInt('MF_SYNC_CURSOR_$username') ?? 0;
    _isMigrated = prefs.getBool('MF_SYNC_MIGRATED_$username') ?? false;
    final versionsJson =
        prefs.getString('MF_SYNC_RECORD_VERSIONS_$username') ?? '{}';
    final versionsMap = jsonDecode(versionsJson) as Map<String, dynamic>;
    _recordVersions =
        versionsMap.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  Future<void> _saveSyncState() async {
    final username = _currentUser?.username ?? '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('MF_SYNC_CURSOR_$username', _syncCursor);
    await prefs.setBool('MF_SYNC_MIGRATED_$username', _isMigrated);
    await prefs.setString(
        'MF_SYNC_RECORD_VERSIONS_$username', jsonEncode(_recordVersions));
  }

  void _markDirty(String recordId) => _dirty.add(recordId);

  void _schedulePush() {
    _pushDebounce?.cancel();
    _pushDebounce = Timer(const Duration(milliseconds: 1500), _pushSync);
  }

  /// 初始化并尝试自动登录
  Future<bool> tryAutoLogin() async {
    // 先加载本地设置
    await _loadHideAmountsSetting();
    await _loadThemeSettings();
    await _loadSyncState();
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
        final key =
            await EncryptionService.deriveKey('local_password', fixedSalt);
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

      // 确保同步状态已从持久化存储加载（tryAutoLogin 已调用过则幂等）
      await _loadSyncState();

      // 清空内存，防止脏数据
      _accounts = [];
      _transactions = [];

      // ── 阶段二：统一全量拉取（登录/刷新/冷启动都走同一路径）──────
      // 不依赖 _syncCursor：无论本地游标如何，登录时都从 seq=0 全量拉，
      // 用「实际拉到的有效记录数」判断是否成功，避免游标残留导致空数据。
      bool loadedFromRecords = false;
      try {
        int since = 0;
        bool hasMore = true;
        int appliedCount = 0;

        while (hasMore) {
          final pullResult =
              await DatabaseService.pullSync(user.username, since);
          for (final record in pullResult.records) {
            await _applyServerRecord(record);
            _recordVersions[record.recordId] = record.version;
            if (!record.deleted) appliedCount++;
          }
          if (pullResult.cursor > since) since = pullResult.cursor;
          hasMore = pullResult.hasMore && pullResult.records.isNotEmpty;
        }

        if (appliedCount > 0) {
          _syncCursor = since;
          _isMigrated = true;
          await _saveSyncState();
          loadedFromRecords = true;
        }
      } catch (e) {
        debugPrint('login full pull failed: $e');
        loadedFromRecords = false;
      }

      // ── 兜底：从旧 blob vault 加载（新用户或迁移前）──────────
      if (!loadedFromRecords) {
        final cloudVault =
            await DatabaseService.getVault(user.username);

        if (cloudVault != null) {
          _vaultVersion = cloudVault['version'] is int
              ? cloudVault['version'] as int
              : 0;
          _vaultUpdatedAt = cloudVault['updatedAt'] as String?;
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
          if (decrypted['expenseCategories'] != null) {
            _expenseCategories =
                List<String>.from(decrypted['expenseCategories']);
            await SettingsService.setExpenseCategories(_expenseCategories);
          } else {
            _expenseCategories =
                await SettingsService.getExpenseCategories(includeSystem: true);
          }
          if (decrypted['incomeCategories'] != null) {
            _incomeCategories =
                List<String>.from(decrypted['incomeCategories']);
            await SettingsService.setIncomeCategories(_incomeCategories);
          } else {
            _incomeCategories =
                await SettingsService.getIncomeCategories(includeSystem: true);
          }
          if (decrypted['accountColors'] != null) {
            _accountColors = List<String>.from(decrypted['accountColors']);
            await SettingsService.setAccountColors(_accountColors);
          } else {
            _accountColors = await SettingsService.getAccountColors();
          }

          // ── 触发 blob→records 迁移推送（异步，不阻塞登录）───
          if (!_isMigrated) {
            _scheduleBlobMigration();
          }
        } else {
          _vaultVersion = 0;
          _vaultUpdatedAt = null;
          // 新用户，加载默认设置
          _expenseCategories =
              await SettingsService.getExpenseCategories(includeSystem: true);
          _incomeCategories =
              await SettingsService.getIncomeCategories(includeSystem: true);
          _accountColors = await SettingsService.getAccountColors();
          // 新用户视为已迁移（无需迁移）
          _isMigrated = true;
          await _saveSyncState();
        }
      }

      // 加载本地设置（如没从 records 里拿到）
      if (_expenseCategories.isEmpty) {
        _expenseCategories =
            await SettingsService.getExpenseCategories(includeSystem: true);
      }
      if (_incomeCategories.isEmpty) {
        _incomeCategories =
            await SettingsService.getIncomeCategories(includeSystem: true);
      }
      if (_accountColors.isEmpty) {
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

  /// blob→records 首次迁移：把所有账户/交易/设置标记为 dirty，异步推送
  void _scheduleBlobMigration() {
    _migrationTimer?.cancel();
    final migratingUser = _currentUser?.username;
    _migrationTimer = Timer(const Duration(milliseconds: 500), () async {
      // 如果用户已切换或登出则放弃
      if (_currentUser == null || _currentUser!.username != migratingUser) {
        return;
      }
      for (final acc in _accounts) {
        _markDirty(acc.id);
      }
      for (final tx in _transactions) {
        _markDirty(tx.id);
      }
      _markDirty('settings');
      await _pushSync();
      // 推送完成后立即做一次全量拉取，把 cursor 推进到正确位置
      await _pullSync();
      // 再次确认用户仍在线才更新迁移标记
      if (_currentUser != null && _currentUser!.username == migratingUser) {
        _isMigrated = true;
        await _saveSyncState();
        debugPrint('blob→records migration completed for $migratingUser');
      }
    });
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
      final result = await DatabaseService.saveVault(
        _currentUser!.username,
        encrypted,
        expectedVersion: _vaultVersion,
      );
      _vaultVersion = result.version;
      _vaultUpdatedAt = result.updatedAt;

      _dbStatus = 'connected';
      notifyListeners();
    } on VaultConflictException {
      _dbStatus = 'conflict';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
    }
  }

  void addAccount(Account account) {
    _accounts.add(account);
    notifyListeners();
    _markDirty(account.id);
    _schedulePush();
  }

  void updateAccount(String id, Map<String, dynamic> fields) {
    final index = _accounts.indexWhere((a) => a.id == id);
    if (index != -1) {
      final acc = _accounts[index];
      _accounts[index] = LedgerService.updateAccount(acc, fields);
      notifyListeners();
      _markDirty(id);
      _schedulePush();
    }
  }

  void deleteAccount(String id) {
    // 收集需要推墓碑的关联交易
    final txToDelete = _transactions
        .where((t) => t.accountId == id || t.toAccountId == id)
        .map((t) => t.id)
        .toList();

    _accounts.removeWhere((a) => a.id == id);
    _transactions.removeWhere((t) => t.accountId == id || t.toAccountId == id);

    // 注册墓碑
    _tombstones[id] = 'account';
    for (final txId in txToDelete) {
      _tombstones[txId] = 'transaction';
    }
    _dirty.add(id);
    _dirty.addAll(txToDelete);

    notifyListeners();
    _schedulePush();
  }

  void addTransaction(Transaction tx) {
    _transactions.insert(0, tx);
    _accounts = LedgerService.applyTransaction(_accounts, tx);
    notifyListeners();
    _markDirty(tx.id);
    _markDirty(tx.accountId);
    if (tx.toAccountId != null) _markDirty(tx.toAccountId!);
    _schedulePush();
  }

  void deleteTransaction(String txId) {
    final txIndex = _transactions.indexWhere((t) => t.id == txId);
    if (txIndex == -1) return; // 记录已不存在，忽略
    final tx = _transactions[txIndex];
    _accounts = LedgerService.applyTransaction(_accounts, tx, reverse: true);
    _transactions.removeAt(txIndex);
    // 推墓碑 + 更新账户余额
    _tombstones[txId] = 'transaction';
    _dirty.add(txId);
    _markDirty(tx.accountId);
    if (tx.toAccountId != null) _markDirty(tx.toAccountId!);
    notifyListeners();
    _schedulePush();
  }

  void updateTransaction(String txId, Map<String, dynamic> updates) {
    final oldTxIndex = _transactions.indexWhere((t) => t.id == txId);
    if (oldTxIndex == -1) return; // 记录已不存在，忽略
    final oldTx = _transactions[oldTxIndex];

    // 创建新交易
    final typeStr = updates['type'] as String;
    final newType = typeStr == 'income'
        ? TransactionType.income
        : typeStr == 'expense'
            ? TransactionType.expense
            : typeStr == 'adjustment'
                ? TransactionType.adjustment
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

    _accounts = LedgerService.replaceTransaction(
      _accounts,
      oldTransaction: oldTx,
      newTransaction: newTx,
    );
    _transactions.removeWhere((t) => t.id == txId);
    _transactions.insert(0, newTx);

    // 标记交易及所有受影响账户为脏
    _markDirty(txId);
    _markDirty(oldTx.accountId);
    if (oldTx.toAccountId != null) _markDirty(oldTx.toAccountId!);
    _markDirty(newTx.accountId);
    if (newTx.toAccountId != null) _markDirty(newTx.toAccountId!);

    notifyListeners();
    _schedulePush();
  }

  void recordBalance(String accountId, double newBalance) {
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index != -1) {
      final acc = _accounts[index];
      _accounts[index] = LedgerService.recordBalance(acc, newBalance);
      notifyListeners();
      _markDirty(accountId);
      _schedulePush();
    }
  }

  void settleAll(DateTime settlementDate) {
    final result = LedgerService.settleAll(_accounts, settlementDate);
    _accounts = result.accounts;
    _transactions.insertAll(0, result.transactions);
    // 标记新交易 + 所有已结算账户
    for (final tx in result.transactions) {
      _markDirty(tx.id);
      _markDirty(tx.accountId);
    }
    for (final acc in result.accounts) {
      _markDirty(acc.id);
    }
    notifyListeners();
    _schedulePush();
  }

  /// 手动调整账户余额：生成一条 adjustment 流水记录（差额），并据此更新余额。
  /// [date] 为该校正归属的日期（通常是所选月份 the 最后一天）；不传则用当前时间。
  /// 替代旧的月底反推矫正——余额变动在流水/账本里显式可追溯。
  void adjustBalance(String accountId, double newBalance,
      {String note = '', DateTime? date}) {
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index == -1) return;
    final acc = _accounts[index];
    final delta = double.parse((newBalance - acc.balance).toStringAsFixed(2));
    if (delta == 0) return;

    addTransaction(Transaction(
      id: const Uuid().v4(),
      accountId: accountId,
      type: TransactionType.adjustment,
      amount: delta,
      category: '余额修正',
      date: date ?? DateTime.now(),
      note: note.isEmpty ? '手动修改余额' : note,
    ));
  }

  /// 校验当前登录用户密码（敏感操作：改余额 / 删账户）。
  /// 用同样的 PBKDF2 派生比对 session key，无需明文存储密码。
  Future<bool> verifyPassword(String password) async {
    final user = _currentUser;
    final sessionKey = _sessionKey;
    if (user == null || sessionKey == null) return false;
    try {
      final key = await EncryptionService.deriveKey(password, user.salt);
      return key == sessionKey;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    _pushDebounce?.cancel();
    _pushDebounce = null;
    _migrationTimer?.cancel();
    _migrationTimer = null;
    _isPushing = false;
    await clearAutoLogin();
    // 先持久化重置状态（_currentUser 仍不为 null，存到正确的用户名 key）
    _syncCursor = 0;
    _recordVersions = {};
    _dirty = {};
    _tombstones = {};
    _isMigrated = false;
    await _saveSyncState();
    // 再清内存
    _currentUser = null;
    _sessionKey = null;
    _accounts = [];
    _transactions = [];
    _expenseCategories = [];
    _incomeCategories = [];
    _accountColors = [];
    _isDataLoaded = false;
    _vaultVersion = 0;
    _vaultUpdatedAt = null;
    notifyListeners();
  }

  // ==================== 设置管理 ====================

  /// 更新支出类别
  Future<void> updateExpenseCategories(List<String> categories) async {
    _expenseCategories = List.from(categories);
    await SettingsService.setExpenseCategories(categories);
    notifyListeners();
    _markDirty('settings');
    _schedulePush();
  }

  /// 更新收入类别
  Future<void> updateIncomeCategories(List<String> categories) async {
    _incomeCategories = List.from(categories);
    await SettingsService.setIncomeCategories(categories);
    notifyListeners();
    _markDirty('settings');
    _schedulePush();
  }

  /// 更新账户颜色
  Future<void> updateAccountColors(List<String> colors) async {
    _accountColors = List.from(colors);
    await SettingsService.setAccountColors(colors);
    notifyListeners();
    _markDirty('settings');
    _schedulePush();
  }

  /// 手动同步数据（从服务器拉取最新数据）
  Future<void> syncData() async {
    if (_currentUser == null || _sessionKey == null) return;
    await _pullSync();
  }

  // ── 阶段二：记录级同步引擎 ──────────────────────────────────

  /// 增量拉取：从 _syncCursor 开始拉，解密合并到内存，推进游标
  Future<void> _pullSync() async {
    if (_currentUser == null || _sessionKey == null) return;
    try {
      _dbStatus = 'syncing';
      notifyListeners();

      bool changed = false;
      bool hasMore = true;
      int since = _syncCursor;

      while (hasMore) {
        final result =
            await DatabaseService.pullSync(_currentUser!.username, since);

        for (final record in result.records) {
          await _applyServerRecord(record);
          _recordVersions[record.recordId] = record.version;
          // 若服务器刚应用了我们自己推的记录，清除 dirty
          _dirty.remove(record.recordId);
          _tombstones.remove(record.recordId);
          changed = true;
        }

        if (result.cursor > since) {
          since = result.cursor;
          _syncCursor = result.cursor;
        }
        hasMore = result.hasMore && result.records.isNotEmpty;
      }

      if (changed) {
        await _saveSyncState();
        notifyListeners();
      }

      _dbStatus = 'connected';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
      debugPrint('pullSync failed: $e');
    }
  }

  /// 防抖推送：把 _dirty 里的所有记录加密后上传，处理冲突（LWW）
  Future<void> _pushSync() async {
    if (_currentUser == null || _sessionKey == null) return;
    if (_dirty.isEmpty) return;
    if (_isPushing) return; // 已有推送进行中，本次跳过（dirty 仍在，下次推送会包含）

    _isPushing = true;
    try {
      final changes = <SyncChange>[];
      final dirtySnapshot = Set<String>.from(_dirty);

      for (final recordId in dirtySnapshot) {
        // 墓碑
        if (_tombstones.containsKey(recordId)) {
          changes.add(SyncChange(
            recordId: recordId,
            type: _tombstones[recordId]!,
            deleted: true,
            expectedVersion: _recordVersions[recordId] ?? 0,
          ));
          continue;
        }

        // meta 设置
        if (recordId == 'settings') {
          final metaData = {
            'expenseCategories': _expenseCategories,
            'incomeCategories': _incomeCategories,
            'accountColors': _accountColors,
          };
          final enc = await EncryptionService.encryptRecord(
              metaData, _sessionKey!);
          changes.add(SyncChange(
            recordId: 'settings',
            type: 'meta',
            iv: enc['iv'],
            data: enc['data'],
            expectedVersion: _recordVersions['settings'] ?? 0,
          ));
          continue;
        }

        // 账户
        final account =
            _accounts.where((a) => a.id == recordId).firstOrNull;
        if (account != null) {
          final enc = await EncryptionService.encryptRecord(
              account.toJson(), _sessionKey!);
          changes.add(SyncChange(
            recordId: recordId,
            type: 'account',
            iv: enc['iv'],
            data: enc['data'],
            expectedVersion: _recordVersions[recordId] ?? 0,
          ));
          continue;
        }

        // 交易
        final tx =
            _transactions.where((t) => t.id == recordId).firstOrNull;
        if (tx != null) {
          final enc =
              await EncryptionService.encryptRecord(tx.toJson(), _sessionKey!);
          changes.add(SyncChange(
            recordId: recordId,
            type: 'transaction',
            iv: enc['iv'],
            data: enc['data'],
            expectedVersion: _recordVersions[recordId] ?? 0,
          ));
          continue;
        }

        // 找不到对应记录（可能在防抖期间被删除），直接清除
        _dirty.remove(recordId);
        _tombstones.remove(recordId);
      }

      if (changes.isEmpty) {
        _dirty.clear();
        return;
      }

      _dbStatus = 'syncing';
      notifyListeners();

      final result = await DatabaseService.pushSync(
          _currentUser!.username, changes);

      // 处理成功应用的记录
      for (final applied in result.applied) {
        _recordVersions[applied.recordId] = applied.version;
        _dirty.remove(applied.recordId);
        _tombstones.remove(applied.recordId);
      }

      // 处理冲突：LWW — 接受服务器版本
      for (final conflict in result.conflicts) {
        await _applyServerRecord(conflict.server);
        _recordVersions[conflict.recordId] = conflict.server.version;
        _dirty.remove(conflict.recordId);
        _tombstones.remove(conflict.recordId);
      }

      // 注意：不从 push 结果更新 _syncCursor
      // cursor 只由 _pullSync 推进，push 返回的 cursor 仅是服务器当前写入位置
      // 若从 push 更新 cursor，下次 login 的增量 pull 会跳过自己推的记录导致数据丢失

      await _saveSyncState();

      _dbStatus = 'connected';
      notifyListeners();
    } catch (e) {
      _dbStatus = 'error';
      notifyListeners();
      debugPrint('pushSync failed: $e');
    } finally {
      _isPushing = false;
      // 若推送期间又有新的 dirty，立即再调度一次
      if (_dirty.isNotEmpty) {
        _schedulePush();
      }
    }
  }

  /// 将服务器单条记录合并到本地内存（pull 和冲突解决共用）
  Future<void> _applyServerRecord(SyncRecord record) async {
    if (record.deleted) {
      _accounts.removeWhere((a) => a.id == record.recordId);
      _transactions.removeWhere((t) => t.id == record.recordId);
      return;
    }

    if (record.iv == null || record.data == null) return;

    final decrypted = await EncryptionService.decryptRecord(
      {'iv': record.iv!, 'data': record.data!},
      _sessionKey!,
    );

    switch (record.type) {
      case 'account':
        final account = Account.fromJson(decrypted);
        final idx = _accounts.indexWhere((a) => a.id == account.id);
        if (idx >= 0) {
          _accounts[idx] = account;
        } else {
          _accounts.add(account);
        }
        break;

      case 'transaction':
        final tx = Transaction.fromJson(decrypted);
        final idx = _transactions.indexWhere((t) => t.id == tx.id);
        if (idx >= 0) {
          _transactions[idx] = tx;
        } else {
          _transactions.insert(0, tx);
        }
        break;

      case 'meta':
        if (decrypted['expenseCategories'] != null) {
          _expenseCategories =
              List<String>.from(decrypted['expenseCategories']);
          await SettingsService.setExpenseCategories(_expenseCategories);
        }
        if (decrypted['incomeCategories'] != null) {
          _incomeCategories =
              List<String>.from(decrypted['incomeCategories']);
          await SettingsService.setIncomeCategories(_incomeCategories);
        }
        if (decrypted['accountColors'] != null) {
          _accountColors = List<String>.from(decrypted['accountColors']);
          await SettingsService.setAccountColors(_accountColors);
        }
        break;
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
  Future<void> restoreFromBackup(BackupData backupData,
      {bool merge = false}) async {
    try {
      if (merge) {
        await _mergeBackupData(backupData);
        for (final acc in _accounts) {
          _markDirty(acc.id);
        }
        for (final tx in _transactions) {
          _markDirty(tx.id);
        }
        _markDirty('settings');
        await _pushSync();
        await saveData();
        debugPrint('Data restored (merge) successfully');
        return;
      }

      // ── 覆盖/替换模式 ─────────────────────────────────────────
      // 替换前快照旧记录的 id（带类型），用于给被移除的记录打墓碑；
      // 否则刷新时全量 pull 会把旧记录从服务器复活，污染/覆盖恢复结果。
      final oldAccountIds = _accounts.map((a) => a.id).toSet();
      final oldTxIds = _transactions.map((t) => t.id).toSet();

      await _replaceWithBackupData(backupData);

      final newIds = <String>{
        ..._accounts.map((a) => a.id),
        ..._transactions.map((t) => t.id),
      };

      // 拉取服务器记录索引（仅取 id→version/type，不写入内存，避免污染已替换的数据）。
      final serverVersions = <String, int>{};
      final serverTypes = <String, String>{};
      final serverDeleted = <String, bool>{};
      if (_currentUser != null) {
        try {
          int since = 0;
          bool hasMore = true;
          while (hasMore) {
            final r =
                await DatabaseService.pullSync(_currentUser!.username, since);
            for (final rec in r.records) {
              serverVersions[rec.recordId] = rec.version;
              serverTypes[rec.recordId] = rec.type;
              serverDeleted[rec.recordId] = rec.deleted;
            }
            if (r.cursor > since) since = r.cursor;
            hasMore = r.hasMore && r.records.isNotEmpty;
          }
        } catch (e) {
          debugPrint('restore: server index pull failed: $e');
        }
      }

      // 用服务器真实版本号校准本地 CAS 版本，确保恢复内容能覆盖服务器旧值，
      // 不会因 expectedVersion 不符触发「接受服务器版本」而把恢复结果回滚。
      serverVersions.forEach((id, v) => _recordVersions[id] = v);

      // 给「服务器上存在、但不在恢复数据里」的记录打墓碑（删除）。
      serverVersions.forEach((id, v) {
        if (id == 'settings') return;
        if (serverDeleted[id] == true) return; // 已是墓碑
        if (newIds.contains(id)) return; // 仍在恢复数据中
        final type = serverTypes[id] ??
            (oldAccountIds.contains(id) ? 'account' : 'transaction');
        _tombstones[id] = type;
        _dirty.add(id);
      });
      // 兜底：服务器索引拉取失败时，至少用本地旧快照打墓碑。
      for (final id in oldAccountIds) {
        if (!newIds.contains(id) && !_tombstones.containsKey(id)) {
          _tombstones[id] = 'account';
          _dirty.add(id);
        }
      }
      for (final id in oldTxIds) {
        if (!newIds.contains(id) && !_tombstones.containsKey(id)) {
          _tombstones[id] = 'transaction';
          _dirty.add(id);
        }
      }

      // 标记恢复后的所有记录为 dirty，推送覆盖。
      for (final acc in _accounts) {
        _markDirty(acc.id);
      }
      for (final tx in _transactions) {
        _markDirty(tx.id);
      }
      _markDirty('settings');

      await _pushSync();
      await saveData();

      debugPrint('Data restored (replace) successfully');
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
    const uuid = Uuid();
    final existingAccountIds = _accounts.map((a) => a.id).toSet();
    final accountIdMap = <String, String>{};

    for (final account in backupData.accounts) {
      String newId = account.id;

      // 如果 ID 冲突，生成新 UUID
      if (existingAccountIds.contains(account.id)) {
        newId = uuid.v4();
        accountIdMap[account.id] = newId;
      }

      _accounts.add(Account(
        id: newId,
        name: account.name,
        type: account.type,
        balance: account.balance,
        recordedBalance: account.recordedBalance,
        color: account.color,
        includeInTotal: account.includeInTotal,
      ));
      existingAccountIds.add(newId);
    }

    // 合并交易（更新账户 ID 引用）
    final existingTransactionIds = _transactions.map((t) => t.id).toSet();

    for (final transaction in backupData.transactions) {
      String newId = transaction.id;
      String newAccountId =
          accountIdMap[transaction.accountId] ?? transaction.accountId;
      String? newToAccountId = transaction.toAccountId != null
          ? (accountIdMap[transaction.toAccountId!] ?? transaction.toAccountId)
          : null;

      // 如果交易 ID 冲突，生成新 UUID
      if (existingTransactionIds.contains(transaction.id)) {
        newId = uuid.v4();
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
      'totalBalance': totalLedgerBalance,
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
