import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/app_provider.dart';
import '../models/transaction_type.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isBarChart = true;
  late int _selectedYear;
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final transactions = provider.transactions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 计算选定年度的收支数据
    final yearlyData = _calculateYearlyData(transactions, _selectedYear);
    final yearIncome = yearlyData.fold<double>(0, (sum, d) => sum + d['income']);
    final yearExpenses = yearlyData.fold<double>(0, (sum, d) => sum + d['expense']);
    final yearNetIncome = yearIncome - yearExpenses;

    // 计算选定月份收支
    final monthStart = DateTime(_selectedYear, _selectedMonth, 1);
    final monthEnd = DateTime(_selectedYear, _selectedMonth + 1, 0, 23, 59, 59);
    final monthIncome = transactions
        .where((t) => t.type == TransactionType.income && 
            !t.date.isBefore(monthStart) && !t.date.isAfter(monthEnd))
        .fold<double>(0, (sum, t) => sum + t.amount);
    final monthExpenses = transactions
        .where((t) => t.type == TransactionType.expense && 
            !t.date.isBefore(monthStart) && !t.date.isAfter(monthEnd))
        .fold<double>(0, (sum, t) => sum + t.amount);
    final monthNetIncome = monthIncome - monthExpenses;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 年份选择器
        _buildYearSelector(isDark),
        const SizedBox(height: 16),

        // 年度收支统计卡片
        _buildYearSummaryCard(yearIncome, yearExpenses, yearNetIncome, isDark),
        const SizedBox(height: 16),

        // 月份收支统计卡片（可切换月份）
        _buildMonthSummaryCard(monthIncome, monthExpenses, monthNetIncome, isDark),
        const SizedBox(height: 24),

        // 月度收支趋势图（1-12月）
        _buildMonthlyTrendChart(yearlyData, isDark),
        const SizedBox(height: 24),

        // 月度净收入趋势
        _buildMonthlyNetIncomeTrend(yearlyData, isDark),
        const SizedBox(height: 24),

        // 支出分类图
        _buildCategoryChart(transactions, isDark),
      ],
    );
  }

  // 年份选择器
  Widget _buildYearSelector(bool isDark) {
    final currentYear = DateTime.now().year;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: _selectedYear > currentYear - 4
                ? () => setState(() => _selectedYear--)
                : null,
          ),
          GestureDetector(
            onTap: () => _showYearPicker(isDark),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$_selectedYear年',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _selectedYear < currentYear
                ? () => setState(() => _selectedYear++)
                : null,
          ),
        ],
      ),
    );
  }

  void _showYearPicker(bool isDark) {
    final currentYear = DateTime.now().year;
    final years = List.generate(10, (i) => currentYear - i);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '选择年份',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: years.map((year) => GestureDetector(
                onTap: () {
                  setState(() => _selectedYear = year);
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: year == _selectedYear
                        ? Theme.of(context).primaryColor
                        : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$year年',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: year == _selectedYear ? FontWeight.bold : FontWeight.normal,
                      color: year == _selectedYear
                          ? Colors.white
                          : (isDark ? Colors.white : Colors.black),
                    ),
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }


  // 年度收支统计卡片
  Widget _buildYearSummaryCard(double income, double expenses, double netIncome, bool isDark) {
    final isPositive = netIncome >= 0;
    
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
            '$_selectedYear年度收支',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem('总收入', income, Colors.green, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem('总支出', expenses, Colors.red, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  '净收入',
                  netIncome,
                  isPositive ? Colors.blue : Colors.orange,
                  isDark,
                  showSign: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 月份收支统计卡片（可切换月份）
  Widget _buildMonthSummaryCard(double income, double expenses, double netIncome, bool isDark) {
    final isPositive = netIncome >= 0;
    final now = DateTime.now();
    final isCurrentMonth = _selectedYear == now.year && _selectedMonth == now.month;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.blue.withOpacity(0.3),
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
        children: [
          // 月份选择器
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      setState(() {
                        if (_selectedMonth > 1) {
                          _selectedMonth--;
                        } else {
                          _selectedMonth = 12;
                          _selectedYear--;
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showMonthPicker(isDark),
                    child: Text(
                      '$_selectedMonth月收支',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: (_selectedYear < now.year || _selectedMonth < now.month)
                        ? () {
                            setState(() {
                              if (_selectedMonth < 12) {
                                _selectedMonth++;
                              } else {
                                _selectedMonth = 1;
                                _selectedYear++;
                              }
                            });
                          }
                        : null,
                  ),
                ],
              ),
              if (isCurrentMonth)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '本月',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem('收入', income, Colors.green, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem('支出', expenses, Colors.red, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  '净收入',
                  netIncome,
                  isPositive ? Colors.blue : Colors.orange,
                  isDark,
                  showSign: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showMonthPicker(bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '选择月份',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                final isSelected = month == _selectedMonth;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedMonth = month);
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).primaryColor
                          : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '$month月',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white : Colors.black),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }


  Widget _buildStatItem(String label, double value, Color color, bool isDark, {bool showSign = false}) {
    final displayValue = showSign && value >= 0 ? '+¥${value.toStringAsFixed(2)}' : '¥${value.toStringAsFixed(2)}';
    
    return Column(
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
          displayValue,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // 计算指定年份的月度数据（1-12月）
  List<Map<String, dynamic>> _calculateYearlyData(List transactions, int year) {
    final monthlyMap = <int, Map<String, double>>{};
    
    // 初始化1-12月
    for (int i = 1; i <= 12; i++) {
      monthlyMap[i] = {'income': 0, 'expense': 0};
    }
    
    // 统计每月数据
    for (var tx in transactions) {
      if (tx.date.year == year) {
        final month = tx.date.month;
        if (tx.type == TransactionType.income) {
          monthlyMap[month]!['income'] = monthlyMap[month]!['income']! + tx.amount;
        } else if (tx.type == TransactionType.expense) {
          monthlyMap[month]!['expense'] = monthlyMap[month]!['expense']! + tx.amount;
        }
      }
    }
    
    return monthlyMap.entries.map((e) => {
      'month': e.key,
      'income': e.value['income']!,
      'expense': e.value['expense']!,
    }).toList()..sort((a, b) => (a['month'] as int).compareTo(b['month'] as int));
  }

  // 月度收支趋势图
  Widget _buildMonthlyTrendChart(List<Map<String, dynamic>> monthlyData, bool isDark) {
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
                '$_selectedYear年月度收支',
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
                '${month}月\n$label: ¥${value.toStringAsFixed(0)}',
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
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${data[value.toInt()]['month']}月',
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
                  '${month}月\n$label: ¥${spot.y.toStringAsFixed(0)}',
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
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${data[value.toInt()]['month']}月',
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


  // 月度净收入趋势
  Widget _buildMonthlyNetIncomeTrend(List<Map<String, dynamic>> monthlyData, bool isDark) {
    final monthlyNetIncome = monthlyData.map((data) => {
      'month': data['month'],
      'netIncome': (data['income'] as double) - (data['expense'] as double),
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
          Text(
            '$_selectedYear年月度净收入',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: _buildNetIncomeChart(monthlyNetIncome, isDark),
          ),
          const SizedBox(height: 16),
          _buildMonthlyNetIncomeList(monthlyNetIncome, isDark),
        ],
      ),
    );
  }

  Widget _buildNetIncomeChart(List<Map<String, dynamic>> data, bool isDark) {
    if (data.isEmpty) return const Center(child: Text('暂无数据'));
    
    final maxY = data.map((d) => (d['netIncome'] as double).abs()).fold<double>(0, (a, b) => a > b ? a : b);
    final double chartMaxY = maxY > 0 ? maxY * 1.3 : 1000.0;
    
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
                '${month}月\n${value >= 0 ? '+' : ''}¥${value.toStringAsFixed(0)}',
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
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${data[value.toInt()]['month']}',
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: data.map((item) {
        final netIncome = item['netIncome'] as double;
        final isPositive = netIncome >= 0;
        final month = item['month'] as int;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                '$month月',
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${isPositive ? '+' : ''}¥${netIncome.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12,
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

  // 支出分类图
  Widget _buildCategoryChart(List transactions, bool isDark) {
    final categoryData = <String, double>{};
    transactions
        .where((t) => t.type == TransactionType.expense && t.date.year == _selectedYear)
        .forEach((t) {
      categoryData[t.category] = (categoryData[t.category] ?? 0) + t.amount;
    });

    final sortedData = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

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
            '$_selectedYear年支出分布',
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
                      Colors.teal,
                      Colors.amber,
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
                  Colors.teal,
                  Colors.amber,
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
}
