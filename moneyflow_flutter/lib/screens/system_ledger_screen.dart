import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../utils/responsive.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';


class SystemLedgerScreen extends StatelessWidget {
  const SystemLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final transactions = provider.transactions;
    final accounts = provider.accounts;

    final adjustments =
        transactions.where((t) => t.isSystemAdjustment).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 按年月分块
    final groupedEntries = <String, List<Transaction>>{};
    for (final t in adjustments) {
      final key = '${t.date.year}年${t.date.month.toString().padLeft(2, '0')}月';
      groupedEntries.putIfAbsent(key, () => []).add(t);
    }


    double decreaseTotal = 0;
    double increaseTotal = 0;

    for (var t in adjustments) {
      final amount = t.signedAdjustmentAmount;
      if (amount < 0) decreaseTotal += amount.abs();
      if (amount > 0) increaseTotal += amount;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 统计卡片 - 使用 Wrap 实现自适应
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _buildStatCard(
              '历史累计调减',
              '¥${decreaseTotal.toStringAsFixed(2)}',
              Colors.red,
              Icons.trending_down,
              context,
            ),
            _buildStatCard(
              '历史累计调增',
              '¥${increaseTotal.toStringAsFixed(2)}',
              Colors.green,
              Icons.trending_up,
              context,
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 标题
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: const Text(
            '系统调账追溯流水',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),

        // 调账记录
        if (adjustments.isEmpty)
          Center(
            child: Container(
              padding: const EdgeInsets.all(48),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 48,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '尚无调账记录',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '您的账面非常精准',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...[
            for (final monthKey in groupedEntries.keys) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Text(
                  monthKey,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey.shade400
                        : Colors.grey.shade600,
                  ),
                ),
              ),
              ...groupedEntries[monthKey]!.map((tx) {
                // 安全地查找账户
                final account = accounts.cast<dynamic>().firstWhere(
                      (a) => a.id == tx.accountId,
                      orElse: () => null,
                    );

                // 如果账户不存在，跳过该交易
                if (account == null) {
                  return const SizedBox.shrink();
                }

                final signedAmount = tx.signedAdjustmentAmount;
                final isLoss = signedAmount < 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => _EditAdjustmentDialog(transaction: tx),
                      );
                    },
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isLoss ? Colors.red.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isLoss ? Icons.trending_down : Icons.trending_up,
                        color: isLoss ? Colors.red : Colors.green,
                      ),
                    ),
                    title: Text(
                      account.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('金额修正 • ${DateFormat('yyyy年MM月dd日').format(tx.date)}'),
                        if (tx.note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            tx.note,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: Text(
                      '${isLoss ? '-' : '+'}¥${signedAmount.abs().toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isLoss ? Colors.red : Colors.green,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon,
      BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);

    // 计算卡片宽度
    double cardWidth;
    if (isMobile) {
      cardWidth = MediaQuery.of(context).size.width - 32; // 全宽
    } else if (isTablet) {
      cardWidth = (MediaQuery.of(context).size.width - 48) / 2; // 2列
    } else {
      cardWidth = (MediaQuery.of(context).size.width - 80) / 3; // 3列
    }

    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _EditAdjustmentDialog extends StatefulWidget {
  final Transaction transaction;
  const _EditAdjustmentDialog({required this.transaction});

  @override
  State<_EditAdjustmentDialog> createState() => _EditAdjustmentDialogState();
}

class _EditAdjustmentDialogState extends State<_EditAdjustmentDialog> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
        text: widget.transaction.amount.toStringAsFixed(2));
    _note = TextEditingController(text: widget.transaction.note);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final amtText = _amount.text.trim();
    final amount = double.tryParse(amtText);
    if (amount == null) {
      setState(() => _error = '请输入有效的金额');
      return;
    }

    final tx = widget.transaction;
    context.read<AppProvider>().updateTransaction(tx.id, {
      'type': 'adjustment',
      'accountId': tx.accountId,
      'toAccountId': tx.toAccountId,
      'amount': amount,
      'category': tx.category,
      'date': tx.date.toIso8601String(),
      'note': _note.text.trim(),
    });
    Navigator.of(context).pop();
  }

  void _delete() {
    context.read<AppProvider>().deleteTransaction(widget.transaction.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('编辑校正记录'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚠️ 注意：修改校正金额会直接导致对应账户的当前余额发生变化。',
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(
                labelText: '调整金额',
                hintText: '0.00',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: '备注说明',
                hintText: '添加备注...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _delete,
          style: TextButton.styleFrom(
            foregroundColor: Colors.red,
          ),
          child: const Text('删除'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('保存修改'),
        ),
      ],
    );
  }
}

