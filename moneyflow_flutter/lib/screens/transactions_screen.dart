import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../utils/responsive.dart';
import '../theme/app_theme.dart';

const _uuid = Uuid();

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filterType = 'all';
  // 记录展开的月份，默认展开当前月份
  late Set<String> _expandedMonths;
  // 记录展开的系统交易组（按月份+日期）
  final Set<String> _expandedSystemGroups = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final currentMonthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _expandedMonths = {currentMonthKey};
  }

  // 按月份分组交易
  Map<String, List<dynamic>> _groupTransactionsByMonth(List transactions) {
    final grouped = <String, List<dynamic>>{};
    for (var tx in transactions) {
      final key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(tx);
    }
    // 按月份倒序排列
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return Map.fromEntries(sortedKeys.map((k) => MapEntry(k, grouped[k]!)));
  }

  // 计算月份统计
  Map<String, double> _calculateMonthStats(
      List<dynamic> transactions, List accounts) {
    double income = 0;
    double expense = 0;
    for (var tx in transactions) {
      if (!_isLedgerStatTransaction(tx, accounts)) continue;
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        expense += tx.amount;
      }
    }
    return {
      'income': income,
      'expense': expense,
      'net': income - expense,
    };
  }

  bool _isOutOfLedgerTransaction(dynamic tx, List accounts) {
    bool accountExcluded(String? accountId) {
      if (accountId == null) return false;
      final account = accounts.cast<dynamic>().firstWhere(
            (a) => a.id == accountId,
            orElse: () => null,
          );
      return account != null && account.includeInTotal == false;
    }

    return accountExcluded(tx.accountId) || accountExcluded(tx.toAccountId);
  }

  bool _isLedgerStatTransaction(dynamic tx, List accounts) {
    return !tx.isSystemAdjustment && !_isOutOfLedgerTransaction(tx, accounts);
  }

  Widget _buildOutOfLedgerTag(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.remove_circle_outline,
            size: 13,
            color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
          ),
          const SizedBox(width: 4),
          Text(
            '未计总账',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final allTransactions = provider.transactions;

    final transactions = _filterType == 'all'
        ? allTransactions
        : allTransactions.where((t) {
            if (_filterType == 'income') {
              return t.type == TransactionType.income && !t.isSystemAdjustment;
            }
            if (_filterType == 'expense') {
              return t.type == TransactionType.expense && !t.isSystemAdjustment;
            }
            if (_filterType == 'transfer') {
              return t.type == TransactionType.transfer;
            }
            return true;
          }).toList();

    final isDesktop = Responsive.isDesktop(context);
    final groupedTransactions = _groupTransactionsByMonth(transactions);

    return Scaffold(
      body: Column(
        children: [
          // 筛选栏
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'all', label: Text('全部')),
                      ButtonSegment(value: 'income', label: Text('收入')),
                      ButtonSegment(value: 'expense', label: Text('支出')),
                      ButtonSegment(value: 'transfer', label: Text('转账')),
                    ],
                    selected: {_filterType},
                    showSelectedIcon: false,
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() => _filterType = newSelection.first);
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor:
                          Theme.of(context).colorScheme.primary,
                      selectedForegroundColor:
                          Theme.of(context).colorScheme.onPrimary,
                      textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter'),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 交易列表
          Expanded(
            child: transactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('暂无交易记录',
                            style: TextStyle(fontSize: 18, color: Colors.grey)),
                        if (accounts.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () => _showTransactionDialog(context),
                            icon: const Icon(Icons.add),
                            label: const Text('创建第一笔交易'),
                          ),
                        ],
                      ],
                    ),
                  )
                : isDesktop
                    ? _buildDesktopGroupedView(groupedTransactions, accounts)
                    : _buildMobileGroupedList(
                        groupedTransactions, accounts, provider),
          ),
        ],
      ),
      floatingActionButton: accounts.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () => _showTransactionDialog(context),
              child: const Icon(Icons.add),
            ),
    );
  }

  // 桌面端按月份分组视图
  Widget _buildDesktopGroupedView(
      Map<String, List<dynamic>> groupedTransactions, List accounts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showStats = _filterType == 'all';

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedTransactions.length,
      itemBuilder: (context, index) {
        final monthKey = groupedTransactions.keys.elementAt(index);
        final monthTransactions = groupedTransactions[monthKey]!;
        final isExpanded = _expandedMonths.contains(monthKey);
        final stats = _calculateMonthStats(monthTransactions, accounts);

        // 解析月份
        final year = int.parse(monthKey.split('-')[0]);
        final month = int.parse(monthKey.split('-')[1]);
        final monthDate = DateTime(year, month);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 月份标题栏 - 简化为 header 样式
            InkWell(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedMonths.remove(monthKey);
                  } else {
                    _expandedMonths.add(monthKey);
                  }
                });
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Row(
                  children: [
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('yyyy年MM月').format(monthDate),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.grey.shade300
                            : Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${monthTransactions.length}笔交易',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.grey.shade500
                            : Colors.grey.shade500,
                      ),
                    ),
                    if (showStats) ...[
                      const Spacer(),
                      Text(
                        '收入 ',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        '¥${stats['income']!.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.positiveGreen
                              : AppColors.positiveGreen,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Text(
                        '支出 ',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        '¥${stats['expense']!.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.dangerRed
                              : AppColors.dangerRed,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Text(
                        '净收入 ',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        '${stats['net']! >= 0 ? '+' : ''}¥${stats['net']!.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: stats['net']! >= 0
                              ? (isDark
                                  ? Colors.blue.shade300
                                  : Colors.blue.shade700)
                              : (isDark
                                  ? Colors.orange.shade300
                                  : Colors.orange.shade700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // 展开的交易列表
            if (isExpanded)
              _buildDesktopTableWithSystemGroups(monthTransactions, accounts),
            // 分隔线
            if (index < groupedTransactions.length - 1)
              Divider(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                height: 1,
              ),
          ],
        );
      },
    );
  }

  // 移动端按月份分组列表
  Widget _buildMobileGroupedList(
      Map<String, List<dynamic>> groupedTransactions, List accounts, provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showStats = _filterType == 'all';

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: groupedTransactions.length,
      itemBuilder: (context, index) {
        final monthKey = groupedTransactions.keys.elementAt(index);
        final monthTransactions = groupedTransactions[monthKey]!;
        final isExpanded = _expandedMonths.contains(monthKey);
        final stats = _calculateMonthStats(monthTransactions, accounts);

        // 解析月份
        final year = int.parse(monthKey.split('-')[0]);
        final month = int.parse(monthKey.split('-')[1]);
        final monthDate = DateTime(year, month);

        // 计算余额快照
        final transactionsWithSnapshots =
            _calculateBalanceSnapshots(monthTransactions, accounts);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 月份标题栏 - 简化为 header 样式
            InkWell(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedMonths.remove(monthKey);
                  } else {
                    _expandedMonths.add(monthKey);
                  }
                });
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        DateFormat('yyyy年MM月').format(monthDate),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${monthTransactions.length}笔',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.grey.shade500
                            : Colors.grey.shade500,
                      ),
                    ),
                    if (showStats) ...[
                      const Spacer(),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '收 ¥${stats['income']!.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.positiveGreen
                                      : AppColors.positiveGreen,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '支 ¥${stats['expense']!.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.dangerRed
                                      : AppColors.dangerRed,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // 展开的交易列表
            if (isExpanded)
              ..._buildTransactionListWithSystemGroups(
                  transactionsWithSnapshots, accounts, provider),
            // 分隔线
            if (index < groupedTransactions.length - 1)
              Divider(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                height: 1,
              ),
          ],
        );
      },
    );
  }

  // 构建交易列表（带系统交易折叠）
  List<Widget> _buildTransactionListWithSystemGroups(
    List<Map<String, dynamic>> transactionsWithSnapshots,
    List accounts,
    dynamic provider,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final widgets = <Widget>[];

    // 检查是否为系统交易
    bool isSystemTx(dynamic tx) {
      return tx.isSystemAdjustment;
    }

    // 获取日期键
    String getDateKey(DateTime date) {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    // 第一遍：按日期分组系统交易
    final systemTxByDate = <String, List<Map<String, dynamic>>>{};
    for (final txData in transactionsWithSnapshots) {
      final tx = txData['transaction'];
      if (isSystemTx(tx)) {
        final dateKey = getDateKey(tx.date);
        systemTxByDate.putIfAbsent(dateKey, () => []);
        systemTxByDate[dateKey]!.add(txData);
      }
    }

    // 第二遍：构建 widget 列表
    final processedDates = <String>{};

    for (final txData in transactionsWithSnapshots) {
      final tx = txData['transaction'];

      if (isSystemTx(tx)) {
        final dateKey = getDateKey(tx.date);
        // 如果这个日期的系统交易还没处理过
        if (!processedDates.contains(dateKey)) {
          processedDates.add(dateKey);
          final systemTxs = systemTxByDate[dateKey]!;

          // 多条系统交易才折叠
          if (systemTxs.length > 1) {
            widgets.add(_buildSystemTransactionGroup(
                systemTxs, accounts, provider, dateKey, isDark));
          } else {
            // 单条直接显示
            final account = accounts.cast<dynamic>().firstWhere(
                  (a) => a.id == tx.accountId,
                  orElse: () => null,
                );
            if (account != null) {
              final toAccount = tx.toAccountId != null
                  ? accounts.cast<dynamic>().firstWhere(
                        (a) => a.id == tx.toAccountId,
                        orElse: () => null,
                      )
                  : null;
              widgets.add(_buildMobileTransactionCard(
                  tx, account, toAccount, txData['snapshot'], provider));
            }
          }
        }
      } else {
        // 普通交易正常显示
        final account = accounts.cast<dynamic>().firstWhere(
              (a) => a.id == tx.accountId,
              orElse: () => null,
            );
        if (account != null) {
          final toAccount = tx.toAccountId != null
              ? accounts.cast<dynamic>().firstWhere(
                    (a) => a.id == tx.toAccountId,
                    orElse: () => null,
                  )
              : null;
          widgets.add(_buildMobileTransactionCard(
              tx, account, toAccount, txData['snapshot'], provider));
        }
      }
    }

    return widgets;
  }

  // 构建系统交易折叠组
  Widget _buildSystemTransactionGroup(
    List<Map<String, dynamic>> systemTxs,
    List accounts,
    dynamic provider,
    String dateKey,
    bool isDark,
  ) {
    final isExpanded = _expandedSystemGroups.contains(dateKey);
    final totalAmount = systemTxs.fold<double>(0, (sum, txData) {
      final tx = txData['transaction'];
      if (tx.isSystemAdjustment) return sum + tx.signedAdjustmentAmount;
      return sum;
    });

    // 解析日期用于显示
    final parts = dateKey.split('-');
    final displayDate = '${parts[1]}-${parts[2]}';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      elevation: isDark ? 0 : 1,
      color: isDark
          ? Colors.grey.shade800.withOpacity(0.6)
          : Colors.orange.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          // 折叠头部
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedSystemGroups.remove(dateKey);
                } else {
                  _expandedSystemGroups.add(dateKey);
                }
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.settings_suggest,
                    size: 20,
                    color: isDark
                        ? Colors.orange.shade300
                        : Colors.orange.shade700,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '系统自动调整',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$displayDate · ${systemTxs.length}笔记录',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${totalAmount >= 0 ? '+' : ''}¥${totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: totalAmount >= 0
                          ? (isDark
                              ? AppColors.positiveGreen
                              : AppColors.positiveGreen)
                          : (isDark
                              ? AppColors.dangerRed
                              : AppColors.dangerRed),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          // 展开的内容
          if (isExpanded)
            ...systemTxs.map((txData) {
              final tx = txData['transaction'];
              final snapshot = txData['snapshot'];
              final account = accounts.cast<dynamic>().firstWhere(
                    (a) => a.id == tx.accountId,
                    orElse: () => null,
                  );
              if (account == null) return const SizedBox.shrink();
              final toAccount = tx.toAccountId != null
                  ? accounts.cast<dynamic>().firstWhere(
                        (a) => a.id == tx.toAccountId,
                        orElse: () => null,
                      )
                  : null;
              return Padding(
                padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                child: _buildMobileTransactionCard(
                    tx, account, toAccount, snapshot, provider),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMobileTransactionCard(dynamic tx, dynamic account,
      dynamic toAccount, Map<String, dynamic> snapshot, provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOutOfLedger =
        account.includeInTotal == false || toAccount?.includeInTotal == false;
    final cardColor = isOutOfLedger
        ? (isDark
            ? Colors.grey.shade900.withOpacity(0.72)
            : Colors.grey.shade50)
        : (isDark ? Colors.grey.shade900 : Colors.white);
    final borderColor = isOutOfLedger
        ? (isDark ? Colors.grey.shade700 : Colors.grey.shade300)
        : Colors.transparent;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      elevation: isDark ? 0 : 1,
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: isOutOfLedger ? 1 : 0),
      ),
      child: InkWell(
        onTap: () => _showTransactionDetail(
            context, tx, account, toAccount, snapshot, provider),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部：账户信息
              if (tx.type == TransactionType.transfer && toAccount != null)
                Row(
                  children: [
                    // 转出账户
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _parseColor(account.color),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  account.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${snapshot['beforeFrom'].toStringAsFixed(2)} → ${snapshot['afterFrom'].toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 箭头
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 18,
                        color: isDark
                            ? Colors.grey.shade500
                            : Colors.grey.shade400,
                      ),
                    ),
                    // 转入账户
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  toAccount.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        isDark ? Colors.white : Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _parseColor(toAccount.color),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (snapshot['beforeTo'] != null &&
                              snapshot['afterTo'] != null)
                            Text(
                              '${snapshot['beforeTo'].toStringAsFixed(2)} → ${snapshot['afterTo'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.blue.shade300
                                    : Colors.blue.shade600,
                                fontFamily: 'monospace',
                              ),
                              textAlign: TextAlign.right,
                            ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                // 非转账时只显示一个账户
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _parseColor(account.color),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${snapshot['beforeFrom'].toStringAsFixed(2)} → ${snapshot['afterFrom'].toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 12),

              // 中间：分类标签和备注
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: tx.type == TransactionType.income
                          ? (isDark
                              ? AppColors.positiveGreen.withOpacity(0.5)
                              : AppColors.lightMint)
                          : tx.type == TransactionType.expense
                              ? (isDark
                                  ? AppColors.dangerRed.withOpacity(0.5)
                                  : const Color(0xFFFFEBEE))
                              : (isDark
                                  ? Colors.blue.shade900.withOpacity(0.5)
                                  : Colors.blue.shade50),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tx.category,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tx.type == TransactionType.income
                            ? (isDark
                                ? AppColors.positiveGreen
                                : AppColors.positiveGreen)
                            : tx.type == TransactionType.expense
                                ? (isDark
                                    ? AppColors.dangerRed
                                    : AppColors.dangerRed)
                                : (isDark
                                    ? Colors.blue.shade300
                                    : Colors.blue.shade700),
                      ),
                    ),
                  ),
                  if (tx.note.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tx.note,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
              if (isOutOfLedger) ...[
                const SizedBox(height: 10),
                _buildOutOfLedgerTag(isDark),
              ],

              const SizedBox(height: 12),

              // 底部：日期和金额对齐
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // 日期
                  Text(
                    DateFormat('MM-dd').format(tx.date),
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          isDark ? Colors.grey.shade500 : Colors.grey.shade500,
                    ),
                  ),
                  // 金额
                  Text(
                    '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: tx.type == TransactionType.income
                          ? (isDark
                              ? AppColors.positiveGreen
                              : AppColors.positiveGreen)
                          : tx.type == TransactionType.expense
                              ? (isDark
                                  ? AppColors.dangerRed
                                  : AppColors.dangerRed)
                              : (isDark ? Colors.blue.shade400 : Colors.blue),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 桌面端带系统交易折叠的表格
  Widget _buildDesktopTableWithSystemGroups(List transactions, List accounts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final transactionsWithSnapshots =
        _calculateBalanceSnapshots(transactions, accounts);

    // 检查是否为系统交易
    bool isSystemTx(dynamic tx) {
      return tx.isSystemAdjustment;
    }

    // 获取日期键
    String getDateKey(DateTime date) {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    // 按日期分组系统交易
    final systemTxByDate = <String, List<Map<String, dynamic>>>{};
    final normalTxList = <Map<String, dynamic>>[];

    for (final txData in transactionsWithSnapshots) {
      final tx = txData['transaction'];
      if (isSystemTx(tx)) {
        final dateKey = getDateKey(tx.date);
        systemTxByDate.putIfAbsent(dateKey, () => []);
        systemTxByDate[dateKey]!.add(txData);
      } else {
        normalTxList.add(txData);
      }
    }

    // 构建折叠组列表
    final systemGroups = <Widget>[];
    systemTxByDate.forEach((dateKey, txList) {
      if (txList.length > 1) {
        systemGroups
            .add(_buildDesktopSystemGroup(txList, accounts, dateKey, isDark));
      } else {
        // 单条系统交易加入普通列表
        normalTxList.insert(0, txList.first);
      }
    });

    // 对普通交易按日期排序
    normalTxList.sort((a, b) {
      final dateA = a['transaction'].date as DateTime;
      final dateB = b['transaction'].date as DateTime;
      return dateB.compareTo(dateA);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 系统交易折叠组
        if (systemGroups.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(children: systemGroups),
          ),
        // 普通交易表格
        if (normalTxList.isNotEmpty)
          _buildDesktopTableFromSnapshots(normalTxList, accounts),
      ],
    );
  }

  // 桌面端系统交易折叠组
  Widget _buildDesktopSystemGroup(
    List<Map<String, dynamic>> systemTxs,
    List accounts,
    String dateKey,
    bool isDark,
  ) {
    final isExpanded = _expandedSystemGroups.contains(dateKey);
    final totalAmount = systemTxs.fold<double>(0, (sum, txData) {
      final tx = txData['transaction'];
      if (tx.isSystemAdjustment) return sum + tx.signedAdjustmentAmount;
      return sum;
    });

    final parts = dateKey.split('-');
    final displayDate = '${parts[1]}-${parts[2]}';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: isDark ? 0 : 1,
      color: isDark
          ? Colors.grey.shade800.withOpacity(0.6)
          : Colors.orange.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedSystemGroups.remove(dateKey);
                } else {
                  _expandedSystemGroups.add(dateKey);
                }
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    Icons.settings_suggest,
                    size: 18,
                    color: isDark
                        ? Colors.orange.shade300
                        : Colors.orange.shade700,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '系统自动调整',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$displayDate · ${systemTxs.length}笔',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${totalAmount >= 0 ? '+' : ''}¥${totalAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: totalAmount >= 0
                          ? (isDark
                              ? AppColors.positiveGreen
                              : AppColors.positiveGreen)
                          : (isDark
                              ? AppColors.dangerRed
                              : AppColors.dangerRed),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 20,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) _buildDesktopTableFromSnapshots(systemTxs, accounts),
        ],
      ),
    );
  }

  // 从快照数据构建桌面端表格
  Widget _buildDesktopTableFromSnapshots(
      List<Map<String, dynamic>> transactionsWithSnapshots, List accounts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            isDark
                ? Colors.grey.shade800.withOpacity(0.3)
                : Colors.grey.shade100,
          ),
          columnSpacing: 24,
          horizontalMargin: 16,
          columns: const [
            DataColumn(
                label:
                    Text('类型', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('分类', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('账户信息',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('余额变化',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('日期', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('金额', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('备注', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('操作', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: _buildDesktopTableRows(
              transactionsWithSnapshots, accounts, isDark),
        ),
      ),
    );
  }

  // 构建桌面端表格行
  List<DataRow> _buildDesktopTableRows(
      List<Map<String, dynamic>> transactionsWithSnapshots,
      List accounts,
      bool isDark) {
    return transactionsWithSnapshots.map<DataRow>((txData) {
      final tx = txData['transaction'];
      final snapshot = txData['snapshot'];

      final account = accounts.cast<dynamic>().firstWhere(
            (a) => a.id == tx.accountId,
            orElse: () => null,
          );

      if (account == null) {
        return DataRow(cells: List.filled(8, const DataCell(Text(''))));
      }

      final toAccount = tx.toAccountId != null
          ? accounts.cast<dynamic>().firstWhere(
                (a) => a.id == tx.toAccountId,
                orElse: () => null,
              )
          : null;

      final isSystemTx = tx.isSystemAdjustment;
      final isOutOfLedger = _isOutOfLedgerTransaction(tx, accounts);

      return DataRow(
        color: isOutOfLedger
            ? WidgetStateProperty.all(
                isDark ? Colors.white.withOpacity(0.04) : Colors.grey.shade100,
              )
            : null,
        cells: [
          // 类型列
          DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tx.type == TransactionType.income
                      ? Icons.arrow_downward
                      : tx.type == TransactionType.expense
                          ? Icons.arrow_upward
                          : Icons.swap_horiz,
                  color: tx.type == TransactionType.income
                      ? AppColors.positiveGreen
                      : tx.type == TransactionType.expense
                          ? AppColors.dangerRed
                          : Colors.blue,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  tx.type == TransactionType.income
                      ? '收入'
                      : tx.type == TransactionType.expense
                          ? '支出'
                          : '转账',
                ),
                if (isOutOfLedger) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: '未计入总账统计',
                    child: Icon(
                      Icons.remove_circle_outline,
                      size: 16,
                      color: isDark ? Colors.grey.shade400 : Colors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 分类列
          DataCell(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: tx.type == TransactionType.income
                    ? AppColors.lightMint
                    : tx.type == TransactionType.expense
                        ? const Color(0xFFFFEBEE)
                        : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: tx.type == TransactionType.income
                      ? AppColors.lightMint
                      : tx.type == TransactionType.expense
                          ? const Color(0xFFFFCDD2)
                          : Colors.blue.shade200,
                ),
              ),
              child: Text(
                tx.category,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: tx.type == TransactionType.income
                      ? AppColors.positiveGreen
                      : tx.type == TransactionType.expense
                          ? AppColors.dangerRed
                          : Colors.blue.shade700,
                ),
              ),
            ),
          ),

          // 账户信息列
          DataCell(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _parseColor(account.color),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        account.name,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (tx.type == TransactionType.transfer &&
                    toAccount != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_forward,
                          size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 4),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _parseColor(toAccount.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          toAccount.name,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 余额变化列
          DataCell(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${snapshot['beforeFrom'].toStringAsFixed(2)} → ${snapshot['afterFrom'].toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontFamily: 'monospace',
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
                if (tx.type == TransactionType.transfer &&
                    snapshot['beforeTo'] != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${snapshot['beforeTo'].toStringAsFixed(2)} → ${snapshot['afterTo'].toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                      color:
                          isDark ? Colors.blue.shade300 : Colors.blue.shade600,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 日期列
          DataCell(Text(DateFormat('MM-dd').format(tx.date))),

          // 金额列
          DataCell(
            Text(
              '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: tx.type == TransactionType.income
                    ? AppColors.positiveGreen
                    : tx.type == TransactionType.expense
                        ? AppColors.dangerRed
                        : Colors.blue,
              ),
            ),
          ),

          // 备注列
          DataCell(
            SizedBox(
              width: 120,
              child: Text(
                tx.note,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color:
                        isDark ? Colors.grey.shade400 : Colors.grey.shade600),
              ),
            ),
          ),

          // 操作列
          DataCell(
            isSystemTx
                ? Text('系统记录',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18),
                        onPressed: () =>
                            _showTransactionDialog(context, transaction: tx),
                        tooltip: '编辑',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            size: 18, color: AppColors.dangerRed),
                        onPressed: () => _confirmDelete(context, tx.id),
                        tooltip: '删除',
                      ),
                    ],
                  ),
          ),
        ],
      );
    }).toList();
  }

  Widget _buildDesktopTable(List transactions, List accounts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 计算每笔交易的余额快照
    final transactionsWithSnapshots =
        _calculateBalanceSnapshots(transactions, accounts);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            isDark
                ? Colors.grey.shade800.withOpacity(0.3)
                : Colors.grey.shade100,
          ),
          columnSpacing: 24,
          horizontalMargin: 16,
          columns: const [
            DataColumn(
                label:
                    Text('类型', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('分类', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('账户信息',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('余额变化',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('日期', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('金额', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('备注', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('操作', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: transactionsWithSnapshots
              .map<DataRow>((txData) {
                final tx = txData['transaction'];
                final snapshot = txData['snapshot'];

                // 安全地查找账户
                final account = accounts.cast<dynamic>().firstWhere(
                      (a) => a.id == tx.accountId,
                      orElse: () => null,
                    );

                // 如果账户不存在，返回空行（实际上会被过滤掉）
                if (account == null) {
                  return DataRow(
                      cells: List.filled(8, const DataCell(Text(''))));
                }

                final toAccount = tx.toAccountId != null
                    ? accounts.cast<dynamic>().firstWhere(
                          (a) => a.id == tx.toAccountId,
                          orElse: () => null,
                        )
                    : null;
                final isOutOfLedger = _isOutOfLedgerTransaction(tx, accounts);

                return DataRow(
                  color: isOutOfLedger
                      ? WidgetStateProperty.all(isDark
                          ? Colors.white.withOpacity(0.04)
                          : Colors.grey.shade100)
                      : null,
                  cells: [
                    // 类型列
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tx.type == TransactionType.income
                                ? Icons.arrow_downward
                                : tx.type == TransactionType.expense
                                    ? Icons.arrow_upward
                                    : Icons.swap_horiz,
                            color: tx.type == TransactionType.income
                                ? AppColors.positiveGreen
                                : tx.type == TransactionType.expense
                                    ? AppColors.dangerRed
                                    : Colors.blue,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tx.type == TransactionType.income
                                ? '收入'
                                : tx.type == TransactionType.expense
                                    ? '支出'
                                    : '转账',
                          ),
                          if (isOutOfLedger) ...[
                            const SizedBox(width: 6),
                            Tooltip(
                              message: '未计入总账统计',
                              child: Icon(
                                Icons.remove_circle_outline,
                                size: 16,
                                color:
                                    isDark ? Colors.grey.shade400 : Colors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 分类列
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: tx.type == TransactionType.income
                              ? AppColors.lightMint
                              : tx.type == TransactionType.expense
                                  ? const Color(0xFFFFEBEE)
                                  : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: tx.type == TransactionType.income
                                ? AppColors.lightMint
                                : tx.type == TransactionType.expense
                                    ? const Color(0xFFFFCDD2)
                                    : Colors.blue.shade200,
                          ),
                        ),
                        child: Text(
                          tx.category,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: tx.type == TransactionType.income
                                ? AppColors.positiveGreen
                                : tx.type == TransactionType.expense
                                    ? AppColors.dangerRed
                                    : Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ),

                    // 账户信息列
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 转出账户
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _parseColor(account.color),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  account.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          // 转入账户（如果是转账）
                          if (tx.type == TransactionType.transfer &&
                              toAccount != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.arrow_forward,
                                    size: 12, color: Colors.grey.shade400),
                                const SizedBox(width: 4),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: _parseColor(toAccount.color),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    toAccount.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 余额变化列
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 转出账户余额变化
                          Text(
                            '${snapshot['beforeFrom'].toStringAsFixed(2)} → ${snapshot['afterFrom'].toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: tx.type == TransactionType.income
                                  ? AppColors.positiveGreen
                                  : tx.type == TransactionType.expense
                                      ? AppColors.dangerRed
                                      : Colors.grey.shade600,
                              fontFamily: 'monospace',
                            ),
                          ),
                          // 转入账户余额变化（如果是转账）
                          if (tx.type == TransactionType.transfer &&
                              snapshot['beforeTo'] != null &&
                              snapshot['afterTo'] != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${snapshot['beforeTo'].toStringAsFixed(2)} → ${snapshot['afterTo'].toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blue.shade600,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 日期列
                    DataCell(Text(DateFormat('yyyy-MM-dd').format(tx.date))),

                    // 金额列
                    DataCell(
                      Text(
                        '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: tx.type == TransactionType.income
                              ? AppColors.positiveGreen
                              : tx.type == TransactionType.expense
                                  ? AppColors.dangerRed
                                  : Colors.blue,
                        ),
                      ),
                    ),

                    // 备注列
                    DataCell(
                      SizedBox(
                        width: 120,
                        child: Text(
                          tx.note.isEmpty ? '-' : tx.note,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ),
                    ),

                    // 操作列
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility, size: 18),
                            onPressed: () => _showTransactionDetail(
                              context,
                              tx,
                              account,
                              toAccount,
                              snapshot,
                              context.read<AppProvider>(),
                            ),
                            tooltip: '查看详情',
                          ),
                          // 系统交易不显示删除按钮
                          if (!tx.isSystemAdjustment)
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: AppColors.dangerRed, size: 18),
                              onPressed: () => _confirmDelete(context, tx.id),
                              tooltip: '删除',
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              })
              .where((row) =>
                  row.cells.first.child is! Text ||
                  (row.cells.first.child as Text).data != '')
              .toList(),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _calculateBalanceSnapshots(
      List transactions, List accounts) {
    // 创建账户余额映射
    final accountBalances = <String, double>{};
    for (var acc in accounts) {
      accountBalances[acc.id] = acc.balance;
    }

    // 按日期和ID排序（最新的在前）
    final sorted = [...transactions]..sort((a, b) {
        final dateDiff = b.date.compareTo(a.date);
        if (dateDiff != 0) return dateDiff;
        return b.id.compareTo(a.id);
      });

    final result = <Map<String, dynamic>>[];

    // 计算每笔交易的余额快照
    for (var tx in sorted) {
      final afterFrom = accountBalances[tx.accountId] ?? 0;
      final afterTo = tx.toAccountId != null
          ? (accountBalances[tx.toAccountId!] ?? 0)
          : null;

      double beforeFrom = afterFrom;
      double? beforeTo = afterTo;

      // 反向计算交易前的余额
      if (tx.isSystemAdjustment) {
        beforeFrom = afterFrom - tx.signedAdjustmentAmount;
      } else if (tx.type == TransactionType.income) {
        beforeFrom = afterFrom - tx.amount;
      } else if (tx.type == TransactionType.expense) {
        beforeFrom = afterFrom + tx.amount;
      } else if (tx.type == TransactionType.transfer &&
          tx.toAccountId != null) {
        beforeFrom = afterFrom + tx.amount;
        beforeTo = afterTo! - tx.amount;
      }

      result.add({
        'transaction': tx,
        'snapshot': {
          'beforeFrom': double.parse(beforeFrom.toStringAsFixed(2)),
          'afterFrom': double.parse(afterFrom.toStringAsFixed(2)),
          'beforeTo': beforeTo != null
              ? double.parse(beforeTo.toStringAsFixed(2))
              : null,
          'afterTo':
              afterTo != null ? double.parse(afterTo.toStringAsFixed(2)) : null,
        },
      });

      // 更新余额映射（向前回溯）
      accountBalances[tx.accountId] = beforeFrom;
      if (tx.toAccountId != null && beforeTo != null) {
        accountBalances[tx.toAccountId!] = beforeTo;
      }
    }

    return result;
  }

  void _showTransactionDetail(
    BuildContext context,
    dynamic tx,
    dynamic account,
    dynamic toAccount,
    Map<String, dynamic> snapshot,
    dynamic provider,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => _TransactionDetailPage(
          tx: tx,
          account: account,
          toAccount: toAccount,
          snapshot: snapshot,
          provider: provider,
          onEdit: (Transaction currentTx) async =>
              _showTransactionDialog(ctx, transaction: currentTx),
        ),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
  }

  void _confirmDelete(BuildContext context, String txId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除交易'),
        content: const Text('确定要删除这笔交易吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<AppProvider>().deleteTransaction(txId);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Future<void> _showTransactionDialog(BuildContext context,
      {Transaction? transaction}) async {
    final provider = context.read<AppProvider>();
    final accounts = provider.accounts;

    // 使用 AppProvider 中的类别
    final expenseCategories = List<String>.from(provider.expenseCategories);
    final incomeCategories = List<String>.from(provider.incomeCategories);
    // 排除系统类别
    expenseCategories.remove('坏账/差额调整');
    incomeCategories.remove('余额同步');

    TransactionType selectedType = transaction?.type ?? TransactionType.expense;
    String selectedAccountId = transaction?.accountId ?? accounts[0].id;
    String? selectedToAccountId = transaction?.toAccountId;
    final amountController = TextEditingController(
      text: transaction?.amount.toString() ?? '',
    );

    // 确保选中的类别在列表中
    String selectedCategory = transaction?.category ??
        (selectedType == TransactionType.income
            ? (incomeCategories.isNotEmpty ? incomeCategories[0] : '其他')
            : (expenseCategories.isNotEmpty ? expenseCategories[0] : '其他'));

    // 如果编辑时类别不在列表中，添加到列表
    if (transaction != null &&
        selectedType == TransactionType.income &&
        !incomeCategories.contains(selectedCategory)) {
      incomeCategories.add(selectedCategory);
    } else if (transaction != null &&
        selectedType == TransactionType.expense &&
        !expenseCategories.contains(selectedCategory)) {
      expenseCategories.add(selectedCategory);
    }

    DateTime selectedDate = transaction?.date ?? DateTime.now();
    final noteController = TextEditingController(text: transaction?.note ?? '');

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(transaction == null ? '新增交易' : '编辑交易'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                        value: TransactionType.expense, label: Text('支出')),
                    ButtonSegment(
                        value: TransactionType.income, label: Text('收入')),
                    ButtonSegment(
                        value: TransactionType.transfer, label: Text('转账')),
                  ],
                  selected: {selectedType},
                  showSelectedIcon: false,
                  onSelectionChanged: (Set<TransactionType> newSelection) {
                    setState(() {
                      selectedType = newSelection.first;
                      selectedCategory = selectedType == TransactionType.income
                          ? incomeCategories[0]
                          : expenseCategories[0];
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedAccountId,
                  decoration: InputDecoration(
                    labelText: selectedType == TransactionType.transfer
                        ? '转出账户'
                        : '记账账户',
                  ),
                  items: accounts.map((acc) {
                    return DropdownMenuItem(
                      value: acc.id,
                      child: Text(
                          '${acc.name} (¥${acc.balance.toStringAsFixed(2)})'),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setState(() => selectedAccountId = value!),
                ),
                if (selectedType == TransactionType.transfer) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedToAccountId,
                    decoration: const InputDecoration(labelText: '转入账户'),
                    items: accounts
                        .where((a) => a.id != selectedAccountId)
                        .map((acc) {
                      return DropdownMenuItem(
                        value: acc.id,
                        child: Text(acc.name),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => selectedToAccountId = value),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: '金额'),
                  keyboardType: TextInputType.number,
                ),
                if (selectedType != TransactionType.transfer) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(labelText: '分类'),
                    items: (selectedType == TransactionType.income
                            ? incomeCategories
                            : expenseCategories)
                        .map((cat) =>
                            DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => selectedCategory = value!),
                  ),
                ],
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('日期'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (date != null) setState(() => selectedDate = date);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(labelText: '备注（可选）'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0) return;

                if (transaction == null) {
                  // 新增交易
                  provider.addTransaction(
                    Transaction(
                      id: _uuid.v4(),
                      accountId: selectedAccountId,
                      toAccountId: selectedToAccountId,
                      type: selectedType,
                      amount: amount,
                      category: selectedType == TransactionType.transfer
                          ? '内部转账'
                          : selectedCategory,
                      date: selectedDate,
                      note: noteController.text,
                    ),
                  );
                } else {
                  // 编辑交易
                  provider.updateTransaction(transaction.id, {
                    'accountId': selectedAccountId,
                    'toAccountId': selectedToAccountId,
                    'type': selectedType.toString().split('.').last,
                    'amount': amount,
                    'category': selectedType == TransactionType.transfer
                        ? '内部转账'
                        : selectedCategory,
                    'date': selectedDate.toIso8601String(),
                    'note': noteController.text,
                  });
                }
                Navigator.pop(context);
              },
              child: Text(transaction == null ? '保存' : '更新'),
            ),
          ],
        ),
      ),
    );
  }
}

// 交易详情页面
class _TransactionDetailPage extends StatefulWidget {
  final dynamic tx;
  final dynamic account;
  final dynamic toAccount;
  final Map<String, dynamic> snapshot;
  final dynamic provider;
  final Future<void> Function(Transaction) onEdit;

  const _TransactionDetailPage({
    required this.tx,
    required this.account,
    required this.toAccount,
    required this.snapshot,
    required this.provider,
    required this.onEdit,
  });

  @override
  State<_TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<_TransactionDetailPage> {
  late dynamic currentTx;
  late dynamic currentAccount;
  late dynamic currentToAccount;
  late Map<String, dynamic> currentSnapshot;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    // 从 provider 获取最新数据
    final accounts = widget.provider.accounts;
    final transactions = widget.provider.transactions;

    // 查找当前交易
    try {
      currentTx = transactions.firstWhere((t) => t.id == widget.tx.id);
      currentAccount = accounts.firstWhere((a) => a.id == currentTx.accountId);
      currentToAccount = currentTx.toAccountId != null
          ? accounts.firstWhere((a) => a.id == currentTx.toAccountId)
          : null;

      // 重新计算余额快照
      currentSnapshot = _calculateSnapshot(
          currentTx, currentAccount, currentToAccount, accounts);
    } catch (e) {
      // 如果交易被删除，关闭页面
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Map<String, dynamic> _calculateSnapshot(
      dynamic tx, dynamic account, dynamic toAccount, List accounts) {
    // 简化版本：使用当前余额作为 after 值
    final afterFrom = account.balance;
    final afterTo = toAccount?.balance;

    double beforeFrom = afterFrom;
    double? beforeTo = afterTo;

    // 反向计算交易前的余额
    if (tx.isSystemAdjustment) {
      beforeFrom = afterFrom - tx.signedAdjustmentAmount;
    } else if (tx.type.toString().contains('income')) {
      beforeFrom = afterFrom - tx.amount;
    } else if (tx.type.toString().contains('expense')) {
      beforeFrom = afterFrom + tx.amount;
    } else if (tx.type.toString().contains('transfer') && toAccount != null) {
      beforeFrom = afterFrom + tx.amount;
      beforeTo = afterTo! - tx.amount;
    }

    return {
      'beforeFrom': double.parse(beforeFrom.toStringAsFixed(2)),
      'afterFrom': double.parse(afterFrom.toStringAsFixed(2)),
      'beforeTo':
          beforeTo != null ? double.parse(beforeTo.toStringAsFixed(2)) : null,
      'afterTo':
          afterTo != null ? double.parse(afterTo.toStringAsFixed(2)) : null,
    };
  }

  // 检查是否为系统交易
  bool get _isSystemTransaction {
    return currentTx.isSystemAdjustment;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('交易详情'),
        // 移动端在 AppBar 显示操作按钮
        actions: isMobile
            ? [
                if (!_isSystemTransaction) ...[
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () async {
                      await widget.onEdit(currentTx);
                      if (mounted) setState(() => _refreshData());
                    },
                    tooltip: '编辑',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _showDeleteDialog(context),
                    tooltip: '删除',
                  ),
                ],
              ]
            : null,
      ),
      body: isMobile ? _buildMobileLayout(isDark) : _buildDesktopLayout(isDark),
    );
  }

  // 移动端布局 - 单列
  Widget _buildMobileLayout(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildTransactionHeader(isDark),
        const SizedBox(height: 32),
        _buildInfoCard(isDark),
      ],
    );
  }

  // 桌面端布局 - 左右分栏
  Widget _buildDesktopLayout(bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 左侧 - 交易信息
        Expanded(
          flex: 2,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildTransactionHeader(isDark),
              const SizedBox(height: 32),
              _buildInfoCard(isDark),
            ],
          ),
        ),
        // 右侧 - 操作面板
        Container(
          width: 280,
          margin: const EdgeInsets.all(24),
          child: Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '操作',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_isSystemTransaction)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: Colors.orange, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '系统记录不可修改',
                              style: TextStyle(
                                color: Colors.orange.shade700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    _buildActionButton(
                      icon: Icons.edit,
                      label: '编辑交易',
                      color: Colors.blue,
                      onPressed: () async {
                        await widget.onEdit(currentTx);
                        if (mounted) setState(() => _refreshData());
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildActionButton(
                      icon: Icons.delete,
                      label: '删除交易',
                      color: AppColors.dangerRed,
                      onPressed: () => _showDeleteDialog(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.5)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildTransactionHeader(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: currentTx.type == TransactionType.income
                  ? AppColors.positiveGreen.withOpacity(0.1)
                  : currentTx.type == TransactionType.expense
                      ? AppColors.dangerRed.withOpacity(0.1)
                      : Colors.blue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              currentTx.type == TransactionType.income
                  ? Icons.arrow_downward
                  : currentTx.type == TransactionType.expense
                      ? Icons.arrow_upward
                      : Icons.swap_horiz,
              color: currentTx.type == TransactionType.income
                  ? AppColors.positiveGreen
                  : currentTx.type == TransactionType.expense
                      ? AppColors.dangerRed
                      : Colors.blue,
              size: 40,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            '${currentTx.type == TransactionType.income ? '+' : currentTx.type == TransactionType.expense ? '-' : ''}¥${currentTx.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: currentTx.type == TransactionType.income
                  ? AppColors.positiveGreen
                  : currentTx.type == TransactionType.expense
                      ? AppColors.dangerRed
                      : Colors.blue,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: currentTx.type == TransactionType.income
                  ? AppColors.lightMint
                  : currentTx.type == TransactionType.expense
                      ? const Color(0xFFFFEBEE)
                      : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: currentTx.type == TransactionType.income
                    ? AppColors.lightMint
                    : currentTx.type == TransactionType.expense
                        ? const Color(0xFFFFCDD2)
                        : Colors.blue.shade200,
              ),
            ),
            child: Text(
              currentTx.category,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: currentTx.type == TransactionType.income
                    ? AppColors.positiveGreen
                    : currentTx.type == TransactionType.expense
                        ? AppColors.dangerRed
                        : Colors.blue.shade700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(bool isDark) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '交易信息',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              Icons.calendar_today,
              '日期',
              DateFormat('yyyy年MM月dd日').format(currentTx.date),
              isDark,
            ),
            const Divider(height: 24),
            _buildInfoRow(
              Icons.account_balance_wallet,
              '账户',
              currentAccount.name,
              isDark,
            ),
            if (currentTx.type == TransactionType.transfer &&
                currentToAccount != null) ...[
              const Divider(height: 24),
              _buildInfoRow(
                Icons.account_balance_wallet,
                '转入账户',
                currentToAccount.name,
                isDark,
              ),
            ],
            const Divider(height: 24),
            _buildInfoRow(
              Icons.trending_up,
              '余额变化',
              '${currentSnapshot['beforeFrom'].toStringAsFixed(2)} → ${currentSnapshot['afterFrom'].toStringAsFixed(2)}',
              isDark,
            ),
            if (currentTx.type == TransactionType.transfer &&
                currentSnapshot['beforeTo'] != null &&
                currentSnapshot['afterTo'] != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: Text(
                  '${currentSnapshot['beforeTo'].toStringAsFixed(2)} → ${currentSnapshot['afterTo'].toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue.shade600,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
            if (currentTx.note.isNotEmpty) ...[
              const Divider(height: 24),
              _buildInfoRow(
                Icons.note,
                '备注',
                currentTx.note,
                isDark,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除交易'),
        content: const Text('确定要删除这笔交易吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.provider.deleteTransaction(currentTx.id);
              Navigator.pop(context); // 关闭对话框
              Navigator.pop(context); // 关闭详情页
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
