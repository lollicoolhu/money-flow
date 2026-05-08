import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../utils/responsive.dart';

class SystemLedgerScreen extends StatelessWidget {
  const SystemLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final transactions = provider.transactions;
    final accounts = provider.accounts;

    final adjustments =
        transactions.where((t) => t.isSystemAdjustment).toList();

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
          ...adjustments.map((tx) {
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
                subtitle:
                    Text('金额修正 • ${DateFormat('yyyy年MM月').format(tx.date)}'),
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
