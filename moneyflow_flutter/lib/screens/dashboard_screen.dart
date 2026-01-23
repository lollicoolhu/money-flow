import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/app_provider.dart';
import '../models/transaction_type.dart';
import '../utils/responsive.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final transactions = provider.transactions;

    final totalBalance = accounts.fold<double>(0, (sum, acc) => sum + acc.balance);
    
    // 计算本月支出
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthExpenses = transactions
        .where((t) => 
            t.type == TransactionType.expense && 
            t.date.isAfter(monthStart))
        .fold<double>(0, (sum, t) => sum + t.amount);

    final crossAxisCount = Responsive.getCrossAxisCount(context);
    final isDesktop = Responsive.isDesktop(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 统计卡片网格
        GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: isDesktop ? 2.5 : Responsive.isMobile(context) ? 2.2 : 1.8,
          children: [
            _buildStatCard(
              '总净资产',
              '¥${totalBalance.toStringAsFixed(2)}',
              Colors.blue,
              Icons.account_balance,
            ),
            _buildStatCard(
              '账户数量',
              '${accounts.length}',
              Colors.green,
              Icons.account_balance_wallet,
            ),
            _buildStatCard(
              '交易记录',
              '${transactions.length}',
              Colors.orange,
              Icons.receipt_long,
            ),
            _buildStatCard(
              '本月支出',
              '¥${monthExpenses.toStringAsFixed(2)}',
              Colors.red,
              Icons.trending_down,
            ),
          ],
        ),
        
        const SizedBox(height: 24),
        
        // 图表区域 - 响应式布局
        if (accounts.isNotEmpty)
          isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildAccountDistribution(accounts)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildRecentTransactions(transactions)),
                  ],
                )
              : Column(
                  children: [
                    _buildAccountDistribution(accounts),
                    const SizedBox(height: 24),
                    _buildRecentTransactions(transactions),
                  ],
                ),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        fontSize: 12,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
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
              const SizedBox(height: 8),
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

  Widget _buildAccountDistribution(List accounts) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
          padding: const EdgeInsets.all(20),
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
            children: [
              Text(
                '账户余额分布',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 250,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 60,
                    pieTouchData: PieTouchData(
                      touchCallback: (FlTouchEvent event, pieTouchResponse) {
                        if (event is FlTapUpEvent && pieTouchResponse?.touchedSection != null) {
                          final index = pieTouchResponse!.touchedSection!.touchedSectionIndex;
                          if (index >= 0 && index < accounts.length) {
                            final account = accounts[index];
                            _showAccountDetail(context, account);
                          }
                        }
                      },
                    ),
                    sections: accounts.map<PieChartSectionData>((acc) {
                      return PieChartSectionData(
                        value: acc.balance,
                        title: '', // 移除数字显示
                        color: _parseColor(acc.color),
                        radius: 50,
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 图例
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: accounts.map<Widget>((acc) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _parseColor(acc.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        acc.name,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey.shade300 : Colors.black87,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentTransactions(List transactions) {
    final recentTx = transactions.take(5).toList();
    
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
          padding: const EdgeInsets.all(20),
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
            children: [
              Text(
                '最近交易',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              if (recentTx.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      '暂无交易记录',
                      style: TextStyle(
                        color: isDark ? Colors.grey.shade500 : Colors.grey,
                      ),
                    ),
                  ),
                )
              else
                ...recentTx.map((tx) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tx.type == TransactionType.income
                                ? Colors.green.withOpacity(isDark ? 0.2 : 0.1)
                                : tx.type == TransactionType.expense
                                    ? Colors.red.withOpacity(isDark ? 0.2 : 0.1)
                                    : Colors.blue.withOpacity(isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            tx.type == TransactionType.income
                                ? Icons.arrow_downward
                                : tx.type == TransactionType.expense
                                    ? Icons.arrow_upward
                                    : Icons.swap_horiz,
                            color: tx.type == TransactionType.income
                                ? Colors.green
                                : tx.type == TransactionType.expense
                                    ? Colors.red
                                    : Colors.blue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.category,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              Text(
                                tx.date.toString().split(' ')[0],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.grey.shade500 : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: tx.type == TransactionType.income
                                ? Colors.green
                                : tx.type == TransactionType.expense
                                    ? Colors.red
                                    : Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Color _parseColor(String hexColor) {
    return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
  }

  void _showAccountDetail(BuildContext context, dynamic account) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _parseColor(account.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                account.name,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('账户类型', account.type),
            const SizedBox(height: 12),
            _buildDetailRow('当前余额', '¥${account.balance.toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
