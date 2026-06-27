import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/transaction_type.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/sankey_flow_diagram.dart';

class FlowDashboardScreen extends StatefulWidget {
  const FlowDashboardScreen({super.key});

  @override
  State<FlowDashboardScreen> createState() => _FlowDashboardScreenState();
}

class _FlowDashboardScreenState extends State<FlowDashboardScreen> {
  // 当前查看的月份（仅取年/月），默认本月。资金流向图与流入/流出/结余统计随之切换。
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  bool _isMonth(DateTime d, DateTime ref) =>
      d.year == ref.year && d.month == ref.month;

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final hide = provider.hideAmounts;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final accounts = provider.ledgerAccounts;
    final netWorth = provider.totalLedgerBalance;

    final now = DateTime.now();
    final isCurrentMonth = _isMonth(_month, now);
    final lastMonthRef = DateTime(_month.year, _month.month - 1);
    final statPrefix = isCurrentMonth ? '本月' : '${_month.month} 月';
    final monthLabel = '${_month.year} 年 ${_month.month} 月';

    double mIncome = 0, mExpense = 0, lastNet = 0;
    final incomeByCat = <String, double>{};
    final expenseByCat = <String, double>{};
    // 本月各账户的流入 / 流出，用于中间账户列：节点高度按总活跃度（流入+流出），
    // 节点内部按收入/支出比例分段，与左右两列同为「本月流量」口径。
    final accIn = <String, double>{};
    final accOut = <String, double>{};
    for (final t in provider.transactions) {
      final isIncome = t.type == TransactionType.income;
      final isExpense = t.type == TransactionType.expense;
      if (_isMonth(t.date, _month)) {
        if (isIncome) {
          mIncome += t.amount;
          incomeByCat[t.category] = (incomeByCat[t.category] ?? 0) + t.amount;
          accIn[t.accountId] = (accIn[t.accountId] ?? 0) + t.amount;
        } else if (isExpense) {
          mExpense += t.amount;
          expenseByCat[t.category] = (expenseByCat[t.category] ?? 0) + t.amount;
          accOut[t.accountId] = (accOut[t.accountId] ?? 0) + t.amount;
        }
      } else if (_isMonth(t.date, lastMonthRef)) {
        if (isIncome) lastNet += t.amount;
        if (isExpense) lastNet -= t.amount;
      }
    }
    final mNet = mIncome - mExpense;

    // month-over-month change of net flow
    double? changePct;
    if (lastNet.abs() > 0.01) {
      changePct = (mNet - lastNet) / lastNet.abs() * 100;
    }

    final sources = incomeByCat.entries
        .map((e) =>
            FlowItem(e.key, e.value, FlowCategoryMeta.of(e.key).colorOf(c)))
        .toList();
    final mids = accounts
        .where((a) => ((accIn[a.id] ?? 0) + (accOut[a.id] ?? 0)) > 0)
        .map((a) {
      final inflow = accIn[a.id] ?? 0;
      final outflow = accOut[a.id] ?? 0;
      return FlowItem(a.name, inflow + outflow, flowParseHex(a.color),
          inflow: inflow, outflow: outflow);
    }).toList();
    final dests = expenseByCat.entries
        .map((e) =>
            FlowItem(e.key, e.value, FlowCategoryMeta.of(e.key).colorOf(c)))
        .toList();
    if (mNet > 0) {
      dests.add(FlowItem('结余储蓄', mNet, c.income));
    }

    final canDrawFlow =
        mids.isNotEmpty && (sources.isNotEmpty || dests.isNotEmpty);

    return LayoutBuilder(
      builder: (context, constraints) {
        // 资金流向图按屏幕可用高度增长；写死的旧值作为最小高度。
        // 上限按桑基图本身的横向比例（viewBox 1000×470）取宽度的一半，
        // 保持好看的横向比例，宽屏下也不会被拉得过高。
        final minFlowH = isMobile ? 320.0 : 420.0;
        const maxHeightToWidth = 0.5;
        final maxFlowH =
            math.max(minFlowH, constraints.maxWidth * maxHeightToWidth);
        // 预留：hero 区 + 间距 + 卡片自身留白与标题行。
        final chrome = isMobile ? 250.0 : 312.0;
        final target = constraints.maxHeight.isFinite
            ? constraints.maxHeight - chrome
            : minFlowH;
        final flowHeight = target.clamp(minFlowH, maxFlowH);
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _hero(context, c, isMobile, hide,
                netWorth: netWorth,
                mIncome: mIncome,
                mExpense: mExpense,
                mNet: mNet,
                changePct: changePct,
                statPrefix: statPrefix,
                monthLabel: monthLabel),
            SizedBox(height: isMobile ? 26 : 40),
            _flowCard(context, c, isMobile, hide,
                sources: sources,
                mids: mids,
                dests: dests,
                canDraw: canDrawFlow,
                monthLabel: monthLabel,
                canGoNext: !isCurrentMonth,
                flowHeight: flowHeight,
                mIncome: mIncome,
                mExpense: mExpense),
          ],
        );
      },
    );
  }

  Widget _hero(
    BuildContext context,
    FlowColors c,
    bool isMobile,
    bool hide, {
    required double netWorth,
    required double mIncome,
    required double mExpense,
    required double mNet,
    required double? changePct,
    required String statPrefix,
    required String monthLabel,
  }) {
    final heroSize = isMobile ? 46.0 : 78.0;
    final statSize = isMobile ? 20.0 : 26.0;

    final netWorthBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 横向 eyebrow 小标签，压在净资产数字上方
        Text(
          'NET WORTH · 净资产',
          style: FlowType.manrope(
            size: 11,
            weight: FontWeight.w600,
            color: c.muted,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          FlowFormat.amount(netWorth, hide: hide),
          style: FlowType.grotesk(
            size: heroSize,
            weight: FontWeight.w700,
            color: c.text,
            letterSpacing: -heroSize * 0.035,
            height: 0.92,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 徽章始终占位，避免在「有/无上月数据」之间切换月份时布局抖动。
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: (changePct == null
                        ? c.muted
                        : (changePct >= 0 ? c.income : c.expense))
                    .withOpacity(c.isDark ? 0.14 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                changePct == null
                    ? '— —'
                    : '${changePct >= 0 ? '▲' : '▼'} ${changePct.abs().toStringAsFixed(1)}%',
                style: FlowType.manrope(
                  size: 12,
                  weight: FontWeight.w700,
                  color: changePct == null
                      ? c.muted
                      : (changePct >= 0 ? c.income : c.expense),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '较上月 · $monthLabel',
              style: FlowType.manrope(size: 13, color: c.muted),
            ),
          ],
        ),
      ],
    );

    final stats = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stat(c, '$statPrefix流入', FlowFormat.amount(mIncome, hide: hide),
            c.income, statSize),
        const SizedBox(width: 30),
        _stat(c, '$statPrefix流出', FlowFormat.amount(mExpense, hide: hide),
            c.expense, statSize),
        const SizedBox(width: 30),
        _stat(
            c,
            '$statPrefix结余',
            FlowFormat.amount(mNet, sign: 'always', hide: hide),
            c.accent,
            statSize),
      ],
    );

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      alignment: WrapAlignment.spaceBetween,
      spacing: 40,
      runSpacing: 18,
      children: [netWorthBlock, stats],
    );
  }

  Widget _stat(
      FlowColors c, String label, String value, Color color, double size) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FlowType.manrope(size: 12, color: c.muted)),
        const SizedBox(height: 5),
        Text(
          value,
          style: FlowType.grotesk(
              size: size, weight: FontWeight.w700, color: color),
        ),
      ],
    );
  }

  Widget _flowCard(
    BuildContext context,
    FlowColors c,
    bool isMobile,
    bool hide, {
    required List<FlowItem> sources,
    required List<FlowItem> mids,
    required List<FlowItem> dests,
    required bool canDraw,
    required String monthLabel,
    required bool canGoNext,
    required double flowHeight,
    required double mIncome,
    required double mExpense,
  }) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.surface2, c.surface],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('资金流向',
                  style: FlowType.grotesk(
                      size: 18, weight: FontWeight.w700, color: c.text)),
              _monthSwitcher(c, monthLabel, canGoNext),
            ],
          ),
          const SizedBox(height: 16),
          if (canDraw)
            SankeyFlowDiagram(
              sources: sources,
              accounts: mids,
              dests: dests,
              hideAmounts: hide,
              height: flowHeight,
            )
          else
            _flowEmpty(c, isMobile),
        ],
      ),
    );
  }

  Widget _monthSwitcher(FlowColors c, String monthLabel, bool canGoNext) {
    Widget arrow(IconData icon, bool enabled, VoidCallback onTap) {
      return InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon,
              size: 18, color: enabled ? c.text : c.muted.withOpacity(0.4)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.surface3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(Icons.chevron_left, true, () => _shiftMonth(-1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(monthLabel,
                style: FlowType.manrope(
                    size: 12, weight: FontWeight.w600, color: c.text)),
          ),
          arrow(Icons.chevron_right, canGoNext, () => _shiftMonth(1)),
        ],
      ),
    );
  }

  Widget _flowEmpty(FlowColors c, bool isMobile) {
    return SizedBox(
      height: isMobile ? 220 : 300,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('〜', style: TextStyle(fontSize: 40, color: c.muted)),
            const SizedBox(height: 12),
            Text(
              '本月暂无资金流动',
              style: FlowType.manrope(size: 14, color: c.muted),
            ),
            const SizedBox(height: 4),
            Text(
              '记录一笔收支后,这里会绘制资金流向图',
              style: FlowType.manrope(size: 12, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
