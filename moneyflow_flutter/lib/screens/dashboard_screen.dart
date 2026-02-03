import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/app_provider.dart';
import '../models/transaction_type.dart';
import '../utils/responsive.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isBarChart = true; // true: 柱状图, false: 折线图

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final transactions = provider.transactions;

    final totalBalance = accounts.fold<double>(0, (sum, acc) => sum + acc.balance);
    
    // 计算本月收支
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthIncome = transactions
        .where((t) => 
            t.type == TransactionType.income && 
            t.date.isAfter(monthStart))
        .fold<double>(0, (sum, t) => sum + t.amount);
    final monthExpenses = transactions
        .where((t) => 
            t.type == TransactionType.expense && 
            t.date.isAfter(monthStart))
        .fold<double>(0, (sum, t) => sum + t.amount);
    final monthTransfer = transactions
        .where((t) => 
            t.type == TransactionType.transfer && 
            t.date.isAfter(monthStart))
        .fold<double>(0, (sum, t) => sum + t.amount);
    
    // 计算本月净收入
    final monthNetIncome = monthIncome - monthExpenses;

    // 计算近12个月数据
    final monthlyData = _calculateMonthlyData(transactions);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 统计卡片 - 使用 Wrap 实现自适应
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _buildStatCard(
              '总净资产',
              '¥${totalBalance.toStringAsFixed(2)}',
              Colors.blue,
              Icons.account_balance,
              context,
            ),
            _buildNetIncomeCard(
              '本月净收入',
              monthNetIncome,
              context,
            ),
            _buildStatCard(
              '本月总收入',
              '¥${monthIncome.toStringAsFixed(2)}',
              Colors.green,
              Icons.trending_up,
              context,
            ),
            _buildStatCard(
              '本月总支出',
              '¥${monthExpenses.toStringAsFixed(2)}',
              Colors.red,
              Icons.trending_down,
              context,
            ),
            _buildTransferCard(
              '内部转账',
              '¥${monthTransfer.toStringAsFixed(2)}',
              context,
            ),
          ],
        ),
        
        const SizedBox(height: 24),
        
        // 月度余额和净收入趋势
        _buildMonthlyBalanceTrend(monthlyData, totalBalance),
        
        const SizedBox(height: 24),
        
        // 近一年收支趋势图
        _buildTrendChart(monthlyData),
        
        const SizedBox(height: 24),
        
        // 支出分类图
        _buildCategoryChart(transactions),
      ],
    );
  }

  List<Map<String, dynamic>> _calculateMonthlyData(List transactions) {
    final now = DateTime.now();
    final monthlyMap = <String, Map<String, double>>{};
    
    // 初始化近12个月
    for (int i = 11; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      monthlyMap[key] = {'income': 0, 'expense': 0};
    }
    
    // 统计每月数据
    for (var tx in transactions) {
      final key = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}';
      if (monthlyMap.containsKey(key)) {
        if (tx.type == TransactionType.income) {
          monthlyMap[key]!['income'] = monthlyMap[key]!['income']! + tx.amount;
        } else if (tx.type == TransactionType.expense) {
          monthlyMap[key]!['expense'] = monthlyMap[key]!['expense']! + tx.amount;
        }
      }
    }
    
    return monthlyMap.entries.map((e) => {
      'month': e.key,
      'income': e.value['income']!,
      'expense': e.value['expense']!,
    }).toList();
  }

  Widget _buildTrendChart(List<Map<String, dynamic>> monthlyData) {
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '近一年收支趋势',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Row(
                    children: [
                      _buildLegend('收入', Colors.green, isDark),
                      const SizedBox(width: 16),
                      _buildLegend('支出', Colors.red, isDark),
                      const SizedBox(width: 16),
                      IconButton(
                        icon: Icon(_isBarChart ? Icons.show_chart : Icons.bar_chart),
                        onPressed: () => setState(() => _isBarChart = !_isBarChart),
                        tooltip: _isBarChart ? '切换到折线图' : '切换到柱状图',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 300,
                child: _isBarChart 
                    ? _buildBarChart(monthlyData, isDark)
                    : _buildLineChart(monthlyData, isDark),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> data, bool isDark) {
    if (data.isEmpty) return const Center(child: Text('暂无数据'));
    
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _getMaxY(data) * 1.2,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: isDark ? Colors.grey.shade800 : Colors.white,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final month = data[groupIndex]['month'];
              final value = rod.toY;
              final label = rodIndex == 0 ? '收入' : '支出';
              return BarTooltipItem(
                '$month\n$label: ¥${value.toStringAsFixed(0)}',
                TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < data.length) {
                  final month = data[value.toInt()]['month'].toString().substring(5);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      month,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000).toStringAsFixed(0)}k',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['income'],
                color: Colors.green,
                width: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
              BarChartRodData(
                toY: entry.value['expense'],
                color: Colors.red,
                width: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data, bool isDark) {
    if (data.isEmpty) return const Center(child: Text('暂无数据'));
    
    return LineChart(
      LineChartData(
        maxY: _getMaxY(data) * 1.2,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: isDark ? Colors.grey.shade800 : Colors.white,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final month = data[spot.x.toInt()]['month'];
                final label = spot.barIndex == 0 ? '收入' : '支出';
                return LineTooltipItem(
                  '$month\n$label: ¥${spot.y.toStringAsFixed(0)}',
                  TextStyle(
                    color: spot.bar.color,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < data.length) {
                  final month = data[value.toInt()]['month'].toString().substring(5);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      month,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000).toStringAsFixed(0)}k',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((e) => 
              FlSpot(e.key.toDouble(), e.value['income'])
            ).toList(),
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.green.withOpacity(0.1),
            ),
          ),
          LineChartBarData(
            spots: data.asMap().entries.map((e) => 
              FlSpot(e.key.toDouble(), e.value['expense'])
            ).toList(),
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.red.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  double _getMaxY(List<Map<String, dynamic>> data) {
    double max = 0;
    for (var item in data) {
      if (item['income'] > max) max = item['income'];
      if (item['expense'] > max) max = item['expense'];
    }
    return max > 0 ? max : 1000;
  }

  Widget _buildCategoryChart(List transactions) {
    final categoryData = <String, double>{};
    transactions
        .where((t) => t.type == TransactionType.expense)
        .forEach((t) {
      categoryData[t.category] = (categoryData[t.category] ?? 0) + t.amount;
    });

    final sortedData = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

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
                '实际支出分布',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 24),
              if (sortedData.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(48),
                    child: Text(
                      '暂无支出明细可供分析',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 300,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 60,
                      sections: sortedData.asMap().entries.map((entry) {
                        final colors = [
                          Colors.blue,
                          Colors.green,
                          Colors.orange,
                          Colors.red,
                          Colors.purple,
                          Colors.pink,
                        ];
                        return PieChartSectionData(
                          value: entry.value.value,
                          title: '${(entry.value.value / categoryData.values.fold(0.0, (a, b) => a + b) * 100).toStringAsFixed(0)}%',
                          color: colors[entry.key % colors.length],
                          radius: 50,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              if (sortedData.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: sortedData.asMap().entries.map((entry) {
                    final colors = [
                      Colors.blue,
                      Colors.green,
                      Colors.orange,
                      Colors.red,
                      Colors.purple,
                      Colors.pink,
                    ];
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: colors[entry.key % colors.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${entry.value.key} (¥${entry.value.value.toStringAsFixed(0)})',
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildLegend(String label, Color color, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color, IconData icon, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    
    // 计算卡片宽度
    double cardWidth;
    if (isMobile) {
      cardWidth = MediaQuery.of(context).size.width - 32; // 全宽减去padding
    } else if (isTablet) {
      cardWidth = (MediaQuery.of(context).size.width - 48) / 2; // 2列
    } else {
      cardWidth = (MediaQuery.of(context).size.width - 80) / 4; // 4列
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

  Widget _buildNetIncomeCard(String title, double value, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    final isPositive = value >= 0;
    final color = isPositive ? Colors.green : Colors.orange;
    
    // 计算卡片宽度
    double cardWidth;
    if (isMobile) {
      cardWidth = MediaQuery.of(context).size.width - 32;
    } else if (isTablet) {
      cardWidth = (MediaQuery.of(context).size.width - 48) / 2;
    } else {
      cardWidth = (MediaQuery.of(context).size.width - 80) / 4;
    }
    
    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 2,
        ),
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
                child: Icon(
                  isPositive ? Icons.savings : Icons.warning_amber,
                  color: color,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${isPositive ? '+' : ''}¥${value.toStringAsFixed(2)}',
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

  // 月度余额和净收入趋势卡片
  Widget _buildMonthlyBalanceTrend(List<Map<String, dynamic>> monthlyData, double currentBalance) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        // 计算每月净收入
        final monthlyNetIncome = monthlyData.map((data) {
          return {
            'month': data['month'],
            'netIncome': (data['income'] as double) - (data['expense'] as double),
          };
        }).toList();
        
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '月度净收入趋势',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '当前余额: ¥${currentBalance.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 200,
                child: _buildNetIncomeChart(monthlyNetIncome, isDark),
              ),
              const SizedBox(height: 16),
              // 月度净收入列表
              _buildMonthlyNetIncomeList(monthlyNetIncome, isDark),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNetIncomeChart(List<Map<String, dynamic>> data, bool isDark) {
    if (data.isEmpty) return const Center(child: Text('暂无数据'));
    
    final maxY = data.map((d) => (d['netIncome'] as double).abs()).reduce((a, b) => a > b ? a : b);
    final chartMaxY = maxY * 1.3;
    
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: chartMaxY,
        minY: -chartMaxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: isDark ? Colors.grey.shade800 : Colors.white,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final month = data[groupIndex]['month'];
              final value = data[groupIndex]['netIncome'] as double;
              return BarTooltipItem(
                '$month\n${value >= 0 ? '+' : ''}¥${value.toStringAsFixed(0)}',
                TextStyle(
                  color: value >= 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < data.length) {
                  final month = data[value.toInt()]['month'].toString().substring(5);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      month,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 45,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000).toStringAsFixed(0)}k',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((entry) {
          final netIncome = entry.value['netIncome'] as double;
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: netIncome,
                color: netIncome >= 0 ? Colors.green : Colors.red,
                width: 12,
                borderRadius: netIncome >= 0
                    ? const BorderRadius.vertical(top: Radius.circular(4))
                    : const BorderRadius.vertical(bottom: Radius.circular(4)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMonthlyNetIncomeList(List<Map<String, dynamic>> data, bool isDark) {
    // 只显示最近6个月
    final recentData = data.length > 6 ? data.sublist(data.length - 6) : data;
    
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: recentData.reversed.map((item) {
        final netIncome = item['netIncome'] as double;
        final isPositive = netIncome >= 0;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isPositive 
                ? Colors.green.withOpacity(0.1) 
                : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isPositive 
                  ? Colors.green.withOpacity(0.3) 
                  : Colors.red.withOpacity(0.3),
            ),
          ),
          child: Column(
            children: [
              Text(
                item['month'].toString().substring(5) + '月',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${isPositive ? '+' : ''}¥${netIncome.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isPositive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTransferCard(String title, String value, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    
    // 计算卡片宽度
    double cardWidth;
    if (isMobile) {
      cardWidth = MediaQuery.of(context).size.width - 32;
    } else if (isTablet) {
      cardWidth = (MediaQuery.of(context).size.width - 48) / 2;
    } else {
      cardWidth = (MediaQuery.of(context).size.width - 80) / 4;
    }
    
    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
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
                    fontSize: 12,
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '不计入收支',
                  style: TextStyle(
                    fontSize: 8,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
