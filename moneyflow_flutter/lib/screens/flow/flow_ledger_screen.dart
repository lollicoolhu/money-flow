import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/flow_widgets.dart';

class FlowLedgerScreen extends StatelessWidget {
  const FlowLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final hide = provider.hideAmounts;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final accountNames = {for (final a in provider.accounts) a.id: a.name};

    final entries = provider.transactions
        .where((t) => t.isSystemAdjustment)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    double pos = 0, neg = 0;
    for (final t in entries) {
      final s = t.signedAdjustmentAmount;
      if (s > 0) {
        pos += s;
      } else {
        neg += s.abs();
      }
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        FlowSectionHeader(
          caption: 'LEDGER',
          title: '校正账本',
          subtitle: '余额校正 · 坏账 · 手动修正的差额追溯',
          titleSize: isMobile ? 28 : 40,
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              child: _summaryCard(c, '累计正向校正',
                  '+${FlowFormat.short(pos, hide: hide)}', c.income),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _summaryCard(c, '累计坏账差额',
                  '−${FlowFormat.short(neg, hide: hide)}', c.expense),
            ),
          ],
        ),
        const SizedBox(height: 22),
        if (entries.isEmpty)
          _empty(c)
        else
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) Container(height: 1, color: c.border),
                  _LedgerRow(
                    kind: entries[i].category,
                    account: accountNames[entries[i].accountId] ?? '账户',
                    note: entries[i].note,
                    date: entries[i].date,
                    signed: entries[i].signedAdjustmentAmount,
                    hide: hide,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _summaryCard(FlowColors c, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FlowType.manrope(size: 12, color: c.muted)),
          const SizedBox(height: 6),
          Text(value,
              style: FlowType.grotesk(
                  size: 26, weight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _empty(FlowColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 24),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('⚖️', style: TextStyle(fontSize: 36, color: c.muted)),
            const SizedBox(height: 12),
            Text('暂无校正记录', style: FlowType.manrope(size: 15, color: c.text2)),
            const SizedBox(height: 4),
            Text('账户余额对账产生的差额会记录在这里',
                style: FlowType.manrope(size: 12, color: c.muted)),
          ],
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  final String kind;
  final String account;
  final String note;
  final DateTime date;
  final double signed;
  final bool hide;

  const _LedgerRow({
    required this.kind,
    required this.account,
    required this.note,
    required this.date,
    required this.signed,
    required this.hide,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final color = signed >= 0 ? c.income : c.expense;
    final amountStr =
        '${signed >= 0 ? '+' : '−'}${FlowFormat.short(signed, hide: hide)}';

    return Container(
      color: c.surface,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(FlowFormat.shortDate(date),
                style: FlowType.grotesk(size: 12, color: c.muted)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(kind,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FlowType.manrope(
                              size: 14,
                              weight: FontWeight.w600,
                              color: c.text)),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(account,
                          style: FlowType.manrope(
                              size: 11,
                              weight: FontWeight.w600,
                              color: color)),
                    ),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FlowType.manrope(size: 12, color: c.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(amountStr,
              style: FlowType.grotesk(
                  size: 18, weight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
