import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';

class AccountTransactionsScreen extends StatefulWidget {
  final Account account;

  const AccountTransactionsScreen({
    super.key,
    required this.account,
  });

  @override
  State<AccountTransactionsScreen> createState() =>
      _AccountTransactionsScreenState();
}

class _AccountTransactionsScreenState extends State<AccountTransactionsScreen> {
  String _filterType = 'all';
  late Set<String> _expandedMonths;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final currentMonthKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _expandedMonths = {currentMonthKey};
  }

  // 获取该账户相关的所有交易
  List<Transaction> _getAccountTransactions(List<Transaction> allTransactions) {
    return allTransactions.where((tx) {
      return tx.accountId == widget.account.id ||
          tx.toAccountId == widget.account.id;
    }).toList();
  }

  // 按月份分组
  Map<String, List<Transaction>> _groupByMonth(List<Transaction> transactions) {
    final grouped = <String, List<Transaction>>{};
    for (var tx in transactions) {
      final key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(tx);
    }
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return Map.fromEntries(sortedKeys.map((k) => MapEntry(k, grouped[k]!)));
  }

  // 计算月份统计（针对该账户）
  Map<String, double> _calculateMonthStats(List<Transaction> transactions) {
    double income = 0;
    double expense = 0;
    for (var tx in transactions) {
      if (tx.isSystemAdjustment) continue;
      // 转入该账户算收入
      if (tx.toAccountId == widget.account.id) {
        income += tx.amount;
      }
      // 从该账户转出或支出
      else if (tx.accountId == widget.account.id) {
        if (tx.type == TransactionType.income) {
          income += tx.amount;
        } else {
          expense += tx.amount;
        }
      }
    }
    return {'income': income, 'expense': expense, 'net': income - expense};
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final allTransactions = provider.transactions;

    // 筛选该账户的交易
    var accountTransactions = _getAccountTransactions(allTransactions);

    // 按类型筛选
    if (_filterType != 'all') {
      accountTransactions = accountTransactions.where((t) {
        if (_filterType == 'income') {
          return !t.isSystemAdjustment &&
              (t.type == TransactionType.income ||
                  t.toAccountId == widget.account.id);
        }
        if (_filterType == 'expense') {
          return !t.isSystemAdjustment &&
              t.type == TransactionType.expense &&
              t.accountId == widget.account.id;
        }
        if (_filterType == 'transfer') {
          return t.type == TransactionType.transfer;
        }
        return true;
      }).toList();
    }

    final groupedTransactions = _groupByMonth(accountTransactions);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _parseColor(widget.account.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${widget.account.name} 流水',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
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
                  ),
                ),
              ],
            ),
          ),
          // 统计信息
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                    '总交易', '${accountTransactions.length}笔', Colors.grey),
              ],
            ),
          ),
          // 交易列表
          Expanded(
            child: accountTransactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('暂无交易记录',
                            style: TextStyle(fontSize: 18, color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: groupedTransactions.length,
                    itemBuilder: (context, index) {
                      final monthKey =
                          groupedTransactions.keys.elementAt(index);
                      final monthTransactions = groupedTransactions[monthKey]!;
                      final isExpanded = _expandedMonths.contains(monthKey);
                      final stats = _calculateMonthStats(monthTransactions);

                      final year = int.parse(monthKey.split('-')[0]);
                      final month = int.parse(monthKey.split('-')[1]);
                      final monthDate = DateTime(year, month);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 月份标题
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
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_down
                                        : Icons.keyboard_arrow_right,
                                    color: isDark
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('yyyy年MM月').format(monthDate),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.grey.shade300
                                          : Colors.grey.shade700,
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
                                  const Spacer(),
                                  Text(
                                    '收 ¥${stats['income']!.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.green.shade300
                                          : Colors.green.shade700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '支 ¥${stats['expense']!.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.red.shade300
                                          : Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // 展开的交易列表
                          if (isExpanded)
                            ...monthTransactions.map((tx) =>
                                _buildTransactionCard(tx, accounts, isDark)),
                          if (index < groupedTransactions.length - 1)
                            Divider(
                              color: isDark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade200,
                              height: 1,
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildTransactionCard(
      Transaction tx, List<Account> accounts, bool isDark) {
    final account = accounts.firstWhere(
      (a) => a.id == tx.accountId,
      orElse: () =>
          Account(id: '', name: '未知账户', type: '', balance: 0, color: '#888888'),
    );
    final toAccount = tx.toAccountId != null
        ? accounts.firstWhere(
            (a) => a.id == tx.toAccountId,
            orElse: () => Account(
                id: '', name: '未知账户', type: '', balance: 0, color: '#888888'),
          )
        : null;

    // 判断这笔交易对当前账户是收入还是支出
    final isIncome = tx.toAccountId == widget.account.id ||
        (tx.accountId == widget.account.id &&
            tx.type == TransactionType.income);
    final isExpense = tx.accountId == widget.account.id &&
        (tx.type == TransactionType.expense ||
            tx.type == TransactionType.transfer);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      elevation: isDark ? 0 : 1,
      color: isDark ? Colors.grey.shade900 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 账户信息
            if (tx.type == TransactionType.transfer && toAccount != null)
              Row(
                children: [
                  Expanded(
                    child: Row(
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
                              fontWeight: account.id == widget.account.id
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color:
                          isDark ? Colors.grey.shade500 : Colors.grey.shade400,
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            toAccount.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: toAccount.id == widget.account.id
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isDark ? Colors.white : Colors.black87,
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
                  ),
                ],
              )
            else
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
                  Text(
                    account.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            // 分类和备注
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isIncome
                        ? (isDark
                            ? Colors.green.shade900.withOpacity(0.5)
                            : Colors.green.shade50)
                        : isExpense
                            ? (isDark
                                ? Colors.red.shade900.withOpacity(0.5)
                                : Colors.red.shade50)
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
                      color: isIncome
                          ? (isDark
                              ? Colors.green.shade300
                              : Colors.green.shade700)
                          : isExpense
                              ? (isDark
                                  ? Colors.red.shade300
                                  : Colors.red.shade700)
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
            const SizedBox(height: 12),
            // 日期和金额
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  DateFormat('MM-dd HH:mm').format(tx.date),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey.shade500 : Colors.grey.shade500,
                  ),
                ),
                Text(
                  '${isIncome ? '+' : '-'}¥${tx.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isIncome
                        ? (isDark ? Colors.green.shade400 : Colors.green)
                        : (isDark ? Colors.red.shade400 : Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
  }
}
