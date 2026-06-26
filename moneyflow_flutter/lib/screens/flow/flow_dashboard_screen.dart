import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/transaction_type.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/sankey_flow_diagram.dart';

class FlowDashboardScreen extends StatelessWidget {
  const FlowDashboardScreen({super.key});

  bool _isThisMonth(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }

  bool _isMonth(DateTime d, DateTime ref) =>
      d.year == ref.year && d.month == ref.month;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final hide = provider.hideAmounts;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final accounts = provider.ledgerAccounts;
    final netWorth = provider.totalLedgerBalance;

    final now = DateTime.now();
    final lastMonthRef = DateTime(now.year, now.month - 1);

    double mIncome = 0, mExpense = 0, lastNet = 0;
    final incomeByCat = <String, double>{};
    final expenseByCat = <String, double>{};
    for (final t in provider.transactions) {
      final isIncome = t.type == TransactionType.income;
      final isExpense = t.type == TransactionType.expense;
      if (_isThisMonth(t.date)) {
        if (isIncome) {
          mIncome += t.amount;
          incomeByCat[t.category] = (incomeByCat[t.category] ?? 0) + t.amount;
        } else if (isExpense) {
          mExpense += t.amount;
          expenseByCat[t.category] = (expenseByCat[t.category] ?? 0) + t.amount;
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
        .where((a) => a.balance > 0)
        .map((a) => FlowItem(a.name, a.balance, flowParseHex(a.color)))
        .toList();
    final dests = expenseByCat.entries
        .map((e) =>
            FlowItem(e.key, e.value, FlowCategoryMeta.of(e.key).colorOf(c)))
        .toList();
    if (mNet > 0) {
      dests.add(FlowItem('结余储蓄', mNet, c.income));
    }

    final canDrawFlow =
        mids.isNotEmpty && (sources.isNotEmpty || dests.isNotEmpty);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _hero(context, c, isMobile, hide,
            netWorth: netWorth,
            mIncome: mIncome,
            mExpense: mExpense,
            mNet: mNet,
            changePct: changePct,
            monthLabel: '${now.year} 年 ${now.month} 月'),
        SizedBox(height: isMobile ? 26 : 40),
        _flowCard(context, c, isMobile, hide,
            sources: sources,
            mids: mids,
            dests: dests,
            canDraw: canDrawFlow,
            mIncome: mIncome,
            mExpense: mExpense),
      ],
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
    required String monthLabel,
  }) {
    final heroSize = isMobile ? 46.0 : 78.0;
    final statSize = isMobile ? 20.0 : 26.0;

    final netWorthBlock = Stack(
      clipBehavior: Clip.none,
      children: [
        // 内容右移让出左侧竖向装饰栏
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  if (changePct != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: (changePct >= 0 ? c.income : c.expense)
                            .withOpacity(c.isDark ? 0.14 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${changePct >= 0 ? '▲' : '▼'} ${changePct.abs().toStringAsFixed(1)}%',
                        style: FlowType.manrope(
                          size: 12,
                          weight: FontWeight.w700,
                          color: changePct >= 0 ? c.income : c.expense,
                        ),
                      ),
                    ),
                  if (changePct != null) const SizedBox(width: 8),
                  Text(
                    '较上月 · $monthLabel',
                    style: FlowType.manrope(size: 13, color: c.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
        // 竖向装饰文字：固定贴左、底对齐，脱离布局流
        Positioned(
          left: 0,
          bottom: 10,
          child: RotatedBox(
            quarterTurns: 3,
            child: Text(
              'NET WORTH',
              style: FlowType.manrope(
                size: 11,
                weight: FontWeight.w600,
                color: c.muted,
                letterSpacing: 11 * 0.3,
              ),
            ),
          ),
        ),
      ],
    );

    final stats = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stat(c, '本月流入', FlowFormat.amount(mIncome, hide: hide), c.income,
            statSize),
        const SizedBox(width: 30),
        _stat(c, '本月流出', FlowFormat.amount(mExpense, hide: hide), c.expense,
            statSize),
        const SizedBox(width: 30),
        _stat(c, '本月结余',
            FlowFormat.amount(mNet, sign: 'always', hide: hide), c.accent,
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
              if (!isMobile)
                Row(
                  children: [
                    Text('← 收入来源',
                        style: FlowType.manrope(size: 11, color: c.muted)),
                    const SizedBox(width: 18),
                    Text('账户',
                        style: FlowType.manrope(size: 11, color: c.muted)),
                    const SizedBox(width: 18),
                    Text('去向 / 结余 →',
                        style: FlowType.manrope(size: 11, color: c.muted)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (canDraw)
            SankeyFlowDiagram(
              sources: sources,
              accounts: mids,
              dests: dests,
              hideAmounts: hide,
              height: isMobile ? 320 : 420,
            )
          else
            _flowEmpty(c, isMobile),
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
