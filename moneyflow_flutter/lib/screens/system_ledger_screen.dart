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

    final adjustments = transactions.where((t) =>
        t.category == '坏账/差额调整' || t.category == '余额同步').toList();

    double badDebtTotal = 0;
    double syncGainTotal = 0;

    for (var t in adjustments) {
      if (t.category == '坏账/差额调整') badDebtTotal += t.amount;
      if (t.category == '余额同步') syncGainTotal += t.amount;
    }

    final isDesktop = Responsive.isDesktop(context);
    final crossAxisCount = Responsive.getCrossAxisCount(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 统计卡片 - 响应式网格
        GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: isDesktop ? 3 : 2,
          children: [
            _buildStatCard(
              '历史累计坏账',
              '¥${badDebtTotal.toStringAsFixed(2)}',
              Colors.red,
              Icons.trending_down,
            ),
            _buildStatCard(
              '历史累计同步收益',
              '¥${syncGainTotal.toStringAsFixed(2)}',
              Colors.green,
              Icons.trending_up,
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
            final account = accounts.firstWhere((a) => a.id == tx.accountId);
            final isLoss = tx.category == '坏账/差额调整';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                subtitle: Text('${tx.category} • ${DateFormat('yyyy-MM-dd').format(tx.date)}'),
                trailing: Text(
                  '${isLoss ? '-' : '+'}¥${tx.amount.toStringAsFixed(2)}',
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

  Widget _buildStatCard(String title, String value, Color color, IconData icon) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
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
              const SizedBox(height: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
