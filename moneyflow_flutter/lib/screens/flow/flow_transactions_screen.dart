import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/transaction.dart';
import '../../models/transaction_type.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/flow_widgets.dart';
import '../../widgets/flow/add_transaction_sheet.dart';

class FlowTransactionsScreen extends StatelessWidget {
  const FlowTransactionsScreen({super.key});

  bool _isThisMonth(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final hide = provider.hideAmounts;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final accountNames = {for (final a in provider.accounts) a.id: a.name};

    final stream = provider.transactions
        .where((t) => !t.isSystemAdjustment)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double mIncome = 0, mExpense = 0;
    for (final t in stream) {
      if (!_isThisMonth(t.date)) continue;
      if (t.type == TransactionType.income) mIncome += t.amount;
      if (t.type == TransactionType.expense) mExpense += t.amount;
    }

    // group by date
    final groups = <String, List<Transaction>>{};
    for (final t in stream) {
      final key =
          '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}';
      groups.putIfAbsent(key, () => []).add(t);
    }
    final dateKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        FlowSectionHeader(
          caption: 'STREAM',
          title: '资金流水',
          subtitle:
              '流入 ${FlowFormat.amount(mIncome, hide: hide)} · 流出 ${FlowFormat.amount(mExpense, hide: hide)}',
          titleSize: isMobile ? 28 : 40,
        ),
        const SizedBox(height: 26),
        if (stream.isEmpty)
          _empty(c)
        else
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Stack(
              children: [
                // timeline rail
                Positioned(
                  left: 9 - 30 + 0.0,
                  top: 6,
                  bottom: 6,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [c.accent, c.accent.withOpacity(0.10)],
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final key in dateKeys)
                      _DateGroup(
                        items: groups[key]!,
                        accountNames: accountNames,
                        hide: hide,
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _empty(FlowColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🌊', style: TextStyle(fontSize: 40, color: c.muted)),
            const SizedBox(height: 12),
            Text('还没有流水记录', style: FlowType.manrope(size: 15, color: c.text2)),
            const SizedBox(height: 4),
            Text('点击底部 ＋ 记一笔', style: FlowType.manrope(size: 12, color: c.muted)),
          ],
        ),
      ),
    );
  }
}

class _DateGroup extends StatelessWidget {
  final List<Transaction> items;
  final Map<String, String> accountNames;
  final bool hide;

  const _DateGroup({
    required this.items,
    required this.accountNames,
    required this.hide,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final date = items.first.date;
    double net = 0;
    for (final t in items) {
      if (t.type == TransactionType.income) net += t.amount;
      if (t.type == TransactionType.expense) net -= t.amount;
    }
    final sumStr = net == 0
        ? ''
        : '${net > 0 ? '+' : '−'}${FlowFormat.short(net, hide: hide)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // header row with node
          Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -30 + 3,
                top: 2,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: c.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.accent, width: 2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Text(FlowFormat.dayLabel(date),
                        style: FlowType.grotesk(
                            size: 16,
                            weight: FontWeight.w700,
                            color: c.text)),
                    const SizedBox(width: 12),
                    Text(FlowFormat.weekday(date),
                        style: FlowType.manrope(size: 12, color: c.muted)),
                    const Spacer(),
                    Text(sumStr,
                        style: FlowType.grotesk(size: 13, color: c.muted)),
                  ],
                ),
              ),
            ],
          ),
          Column(
            children: [
              for (final t in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _TxRow(
                    tx: t,
                    accountName: accountNames[t.accountId] ?? '账户',
                    hide: hide,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  final Transaction tx;
  final String accountName;
  final bool hide;

  const _TxRow({
    required this.tx,
    required this.accountName,
    required this.hide,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final meta = FlowCategoryMeta.of(tx.category);
    final dotColor = meta.colorOf(c);

    String amountStr;
    Color amtColor;
    if (tx.type == TransactionType.income) {
      amountStr = FlowFormat.amount(tx.amount, sign: 'always', hide: hide);
      amtColor = c.income;
    } else if (tx.type == TransactionType.expense) {
      amountStr = '−${FlowFormat.short(tx.amount, hide: hide)}';
      amtColor = c.expense;
    } else {
      amountStr = FlowFormat.short(tx.amount, hide: hide);
      amtColor = c.blue;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => AddTransactionSheet(existing: tx),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dotColor.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(meta.icon, style: const TextStyle(fontSize: 15)),
              ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tx.category,
                    style: FlowType.manrope(
                        size: 14, weight: FontWeight.w600, color: c.text)),
                const SizedBox(height: 1),
                Text(
                  tx.note.isEmpty
                      ? accountName
                      : '${tx.note} · $accountName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.manrope(size: 12, color: c.muted),
                ),
              ],
            ),
          ),
              const SizedBox(width: 10),
              Text(amountStr,
                  style: FlowType.grotesk(
                      size: 16, weight: FontWeight.w700, color: amtColor)),
            ],
          ),
        ),
      ),
    );
  }
}
