// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/app_provider.dart';
import '../models/transaction_type.dart';
import '../theme/app_theme.dart';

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
    final transactions = provider.ledgerTransactions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 计算选定年度的收支数据
    final yearlyData = _calculateYearlyData(transactions, _selectedYear);
    final yearIncome =
        yearlyData.fold<double>(0, (sum, d) => sum + d['income']);
    final yearExpenses =
        yearlyData.fold<double>(0, (sum, d) => sum + d['expense']);
    final yearNetIncome = yearIncome - yearExpenses;

    // 计算选定月份收支
    final monthStart = DateTime(_selectedYear, _selectedMonth, 1);
    final monthEnd = DateTime(_selectedYear, _selectedMonth + 1, 0, 23, 59, 59);
    final monthIncome = transactions
        .where((t) =>
            t.type == TransactionType.income &&
            !t.isSystemAdjustment &&
            !t.date.isBefore(monthStart) &&
            !t.date.isAfter(monthEnd))
        .fold<double>(0, (sum, t) => sum + t.amount);
    final monthExpenses = transactions
        .where((t) =>
            t.type == TransactionType.expense &&
            !t.isSystemAdjustment &&
            !t.date.isBefore(monthStart) &&
            !t.date.isAfter(monthEnd))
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
        _buildMonthSummaryCard(
            monthIncome, monthExpenses, monthNetIncome, isDark),
        const SizedBox(height: 24),

        // 月度收支趋势图（1-12月，含净收入）
        _buildMonthlyTrendChart(yearlyData, isDark),
        const SizedBox(height: 24),

        // 支出分类图
        _buildCategoryChart(transactions, isDark),
      ],
    );
  }

  // 年份选择器
  Widget _buildYearSelector(bool isDark) {
    final currentYear = DateTime.now().year;
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final btnBg = isDark ? const Color(0xFF2a2c2a) : AppColors.lightSurface;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildNavButton(
            icon: Icons.chevron_left,
            onPressed: _selectedYear > currentYear - 4
                ? () => setState(() => _selectedYear--)
                : null,
            isDark: isDark,
            bgColor: btnBg,
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _showYearPicker(isDark),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: btnBg,
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Text(
                '$_selectedYear年',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildNavButton(
            icon: Icons.chevron_right,
            onPressed: _selectedYear < currentYear
                ? () => setState(() => _selectedYear++)
                : null,
            isDark: isDark,
            bgColor: btnBg,
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required bool isDark,
    required Color bgColor,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Icon(
          icon,
          size: 20,
          color: onPressed != null
              ? (isDark ? Colors.white : AppColors.nearBlack)
              : (isDark ? AppColors.gray : AppColors.gray),
        ),
      ),
    );
  }

  void _showYearPicker(bool isDark) {
    final currentYear = DateTime.now().year;
    final years = List.generate(10, (i) => currentYear - i);
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final btnBg = isDark ? const Color(0xFF2a2c2a) : AppColors.lightSurface;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    showModalBottomSheet(
      context: context,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '选择年份',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textColor,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: years.map((year) {
                final isSelected = year == _selectedYear;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedYear = year);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : btnBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : borderColor,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$year年',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Theme.of(context).colorScheme.onPrimary
                            : textColor,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // 年度收支统计卡片
  Widget _buildYearSummaryCard(
      double income, double expenses, double netIncome, bool isDark) {
    final isPositive = netIncome >= 0;
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$_selectedYear年度收支',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                    '总收入', income, AppColors.positiveGreen, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                    '总支出', expenses, AppColors.dangerRed, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  '净收入',
                  netIncome,
                  isPositive ? AppColors.positiveGreen : AppColors.dangerRed,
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
  Widget _buildMonthSummaryCard(
      double income, double expenses, double netIncome, bool isDark) {
    final isPositive = netIncome >= 0;
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedYear == now.year && _selectedMonth == now.month;
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final btnBg = isDark ? const Color(0xFF2a2c2a) : AppColors.lightSurface;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .primary
              .withOpacity(isDark ? 0.5 : 0.6),
          width: 1,
        ),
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
                  _buildMonthNavButton(
                    icon: Icons.chevron_left,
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
                    isDark: isDark,
                    bgColor: btnBg,
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _showMonthPicker(isDark),
                    child: Text(
                      '$_selectedMonth月收支',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildMonthNavButton(
                    icon: Icons.chevron_right,
                    onPressed:
                        (_selectedYear < now.year || _selectedMonth < now.month)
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
                    isDark: isDark,
                    bgColor: btnBg,
                  ),
                ],
              ),
              if (isCurrentMonth)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    '本月',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                    '收入', income, AppColors.positiveGreen, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child:
                    _buildStatItem('支出', expenses, AppColors.dangerRed, isDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  '净收入',
                  netIncome,
                  isPositive ? AppColors.positiveGreen : AppColors.dangerRed,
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

  Widget _buildMonthNavButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required bool isDark,
    required Color bgColor,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onPressed != null
              ? (isDark ? Colors.white : AppColors.nearBlack)
              : AppColors.gray,
        ),
      ),
    );
  }

  void _showMonthPicker(bool isDark) {
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final btnBg = isDark ? const Color(0xFF2a2c2a) : AppColors.lightSurface;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    showModalBottomSheet(
      context: context,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '选择月份',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textColor,
                fontFamily: 'Inter',
              ),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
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
                          ? Theme.of(context).colorScheme.primary
                          : btnBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : borderColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$month月',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : textColor,
                          fontFamily: 'Inter',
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

  Widget _buildStatItem(String label, double value, Color color, bool isDark,
      {bool showSign = false}) {
    final provider = context.read<AppProvider>();
    final displayValue = provider.hideAmounts
        ? '****'
        : (showSign && value >= 0
            ? '+¥${value.toStringAsFixed(2)}'
            : '¥${value.toStringAsFixed(2)}');
    final mutedColor = isDark ? AppColors.gray : AppColors.gray;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: mutedColor,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            displayValue,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: color,
              fontFamily: 'Inter',
            ),
            maxLines: 1,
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
        if (tx.isSystemAdjustment) {
          continue;
        }
        if (tx.type == TransactionType.income) {
          monthlyMap[month]!['income'] =
              monthlyMap[month]!['income']! + tx.amount;
        } else if (tx.type == TransactionType.expense) {
          monthlyMap[month]!['expense'] =
              monthlyMap[month]!['expense']! + tx.amount;
        }
      }
    }

    return monthlyMap.entries
        .map((e) => {
              'month': e.key,
              'income': e.value['income']!,
              'expense': e.value['expense']!,
            })
        .toList()
      ..sort((a, b) => (a['month'] as int).compareTo(b['month'] as int));
  }

  // 月度收支趋势图
  Widget _buildMonthlyTrendChart(
      List<Map<String, dynamic>> monthlyData, bool isDark) {
    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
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
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  fontFamily: 'Inter',
                ),
              ),
              Row(
                children: [
                  _buildLegend('收入', AppColors.positiveGreen, isDark),
                  const SizedBox(width: 10),
                  _buildLegend('支出', AppColors.dangerRed, isDark),
                  const SizedBox(width: 10),
                  _buildLegend(
                      '净收入', Theme.of(context).colorScheme.primary, isDark),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(
                      _isBarChart ? Icons.show_chart : Icons.bar_chart,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _isBarChart = !_isBarChart),
                    tooltip: _isBarChart ? '切换到折线图' : '切换到柱状图',
                    color: textColor,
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
    if (data.isEmpty)
      return const Center(
          child: Text('暂无数据', style: TextStyle(color: AppColors.gray)));

    double maxVal = 0;
    double minVal = 0;
    for (var item in data) {
      final income = item['income'] as double;
      final expense = item['expense'] as double;
      final netIncome = income - expense;
      if (income > maxVal) maxVal = income;
      if (expense > maxVal) maxVal = expense;
      if (netIncome > maxVal) maxVal = netIncome;
      if (netIncome < minVal) minVal = netIncome;
    }
    final chartMaxY = maxVal * 1.2;
    final chartMinY = minVal < 0 ? minVal * 1.2 : 0.0;
    final gridColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;
    final textColor = isDark ? AppColors.gray : AppColors.gray;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: chartMaxY,
        minY: chartMinY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: isDark ? const Color(0xFF2a2c2a) : Colors.white,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final month = data[groupIndex]['month'];
              final labels = ['收入', '支出', '净收入'];
              final value = rod.toY;
              return BarTooltipItem(
                '${month}月\n${labels[rodIndex]}: ¥${value.toStringAsFixed(0)}',
                TextStyle(
                  color: isDark ? Colors.white : AppColors.nearBlack,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  fontFamily: 'Inter',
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
                          fontSize: 10, color: textColor, fontFamily: 'Inter'),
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
                      fontSize: 10, color: textColor, fontFamily: 'Inter'),
                );
              },
            ),
          ),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: gridColor,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((entry) {
          final netIncome = (entry.value['income'] as double) -
              (entry.value['expense'] as double);
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['income'],
                color: AppColors.positiveGreen,
                width: 6,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(3)),
              ),
              BarChartRodData(
                toY: entry.value['expense'],
                color: AppColors.dangerRed,
                width: 6,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(3)),
              ),
              BarChartRodData(
                toY: netIncome,
                color: Theme.of(context).colorScheme.primary,
                width: 6,
                borderRadius: netIncome >= 0
                    ? const BorderRadius.vertical(top: Radius.circular(3))
                    : const BorderRadius.vertical(bottom: Radius.circular(3)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data, bool isDark) {
    if (data.isEmpty)
      return const Center(
          child: Text('暂无数据', style: TextStyle(color: AppColors.gray)));

    double maxVal = 0;
    double minVal = 0;
    for (var item in data) {
      final income = item['income'] as double;
      final expense = item['expense'] as double;
      final netIncome = income - expense;
      if (income > maxVal) maxVal = income;
      if (expense > maxVal) maxVal = expense;
      if (netIncome > maxVal) maxVal = netIncome;
      if (netIncome < minVal) minVal = netIncome;
    }
    final chartMaxY = maxVal * 1.2;
    final chartMinY = minVal < 0 ? minVal * 1.2 : 0.0;
    final gridColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;
    final textColor = isDark ? AppColors.gray : AppColors.gray;

    return LineChart(
      LineChartData(
        maxY: chartMaxY,
        minY: chartMinY,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: isDark ? const Color(0xFF2a2c2a) : Colors.white,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final month = data[spot.x.toInt()]['month'];
                final labels = ['收入', '支出', '净收入'];
                return LineTooltipItem(
                  '${month}月\n${labels[spot.barIndex]}: ¥${spot.y.toStringAsFixed(0)}',
                  TextStyle(
                    color: spot.bar.color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    fontFamily: 'Inter',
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
                          fontSize: 10, color: textColor, fontFamily: 'Inter'),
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
                      fontSize: 10, color: textColor, fontFamily: 'Inter'),
                );
              },
            ),
          ),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: gridColor,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value['income']))
                .toList(),
            isCurved: true,
            color: AppColors.positiveGreen,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.positiveGreen.withOpacity(0.1),
            ),
          ),
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((e) => FlSpot(e.key.toDouble(), e.value['expense']))
                .toList(),
            isCurved: true,
            color: AppColors.dangerRed,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.dangerRed.withOpacity(0.1),
            ),
          ),
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map((e) => FlSpot(
                    e.key.toDouble(),
                    (e.value['income'] as double) -
                        (e.value['expense'] as double)))
                .toList(),
            isCurved: true,
            color: Theme.of(context).colorScheme.primary,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  // 支出分类图
  Widget _buildCategoryChart(List transactions, bool isDark) {
    final categoryData = <String, double>{};
    transactions
        .where((t) =>
            t.type == TransactionType.expense &&
            !t.isSystemAdjustment &&
            t.date.year == _selectedYear)
        .forEach((t) {
      categoryData[t.category] = (categoryData[t.category] ?? 0) + t.amount;
    });

    final sortedData = categoryData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final bgColor = isDark ? const Color(0xFF1e201e) : AppColors.background;
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;
    final mutedColor = isDark ? AppColors.gray : AppColors.gray;

    final chartColors = [
      Theme.of(context).colorScheme.primary,
      AppColors.positiveGreen,
      AppColors.brightOrange,
      AppColors.dangerRed,
      const Color(0xFF818CF8),
      const Color(0xFFEC4899),
      const Color(0xFF14B8A6),
      AppColors.warningYellow,
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$_selectedYear年支出分布',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textColor,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 24),
          if (sortedData.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: Text(
                  '暂无支出明细可供分析',
                  style: TextStyle(color: AppColors.gray, fontFamily: 'Inter'),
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
                    return PieChartSectionData(
                      value: entry.value.value,
                      title:
                          '${(entry.value.value / categoryData.values.fold(0.0, (a, b) => a + b) * 100).toStringAsFixed(0)}%',
                      color: chartColors[entry.key % chartColors.length],
                      radius: 50,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: 'Inter',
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
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: chartColors[entry.key % chartColors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${entry.value.key} (¥${entry.value.value.toStringAsFixed(0)})',
                      style: TextStyle(
                        fontSize: 11,
                        color: textColor,
                        fontFamily: 'Inter',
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
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.gray : AppColors.warmDark,
            fontFamily: 'Inter',
          ),
        ),
      ],
    );
  }
}
