import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/flow_widgets.dart';
import '../../models/transaction.dart';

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

    // 按年月分块
    final groupedEntries = <String, List<Transaction>>{};
    for (final t in entries) {
      final key = '${t.date.year}年${t.date.month.toString().padLeft(2, '0')}月';
      groupedEntries.putIfAbsent(key, () => []).add(t);
    }

    return FlowStickyHeaderPage(
      header: FlowSectionHeader(
        caption: 'LEDGER',
        title: '校正账本',
        subtitle: '手动修改账户余额产生的差额，逐笔可追溯',
        titleSize: isMobile ? 28 : 40,
      ),
      children: [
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
          ...[
            for (final monthKey in groupedEntries.keys) ...[
              Padding(
                padding: const EdgeInsets.only(top: 18, bottom: 8, left: 4),
                child: Text(
                  monthKey,
                  style: FlowType.manrope(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.muted,
                  ),
                ),
              ),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < groupedEntries[monthKey]!.length; i++) ...[
                      if (i > 0) Container(height: 1, color: c.border),
                      _LedgerRow(
                        transaction: groupedEntries[monthKey]![i],
                        account: accountNames[groupedEntries[monthKey]![i].accountId] ?? '账户',
                        hide: hide,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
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
            Text('在账户页修改余额时，差额会记录在这里',
                style: FlowType.manrope(size: 12, color: c.muted)),
          ],
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  final Transaction transaction;
  final String account;
  final bool hide;

  const _LedgerRow({
    required this.transaction,
    required this.account,
    required this.hide,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final signed = transaction.signedAdjustmentAmount;
    final color = signed >= 0 ? c.income : c.expense;
    final amountStr =
        '${signed >= 0 ? '+' : '−'}${FlowFormat.short(signed, hide: hide)}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _EditAdjustmentSheet(transaction: transaction),
        ),
        child: Container(
          color: c.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: Text(FlowFormat.shortDate(transaction.date),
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
                          child: Text(transaction.category,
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
                    if (transaction.note.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(transaction.note,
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
        ),
      ),
    );
  }
}

class _EditAdjustmentSheet extends StatefulWidget {
  final Transaction transaction;
  const _EditAdjustmentSheet({required this.transaction});

  @override
  State<_EditAdjustmentSheet> createState() => _EditAdjustmentSheetState();
}

class _EditAdjustmentSheetState extends State<_EditAdjustmentSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
        text: widget.transaction.amount.toStringAsFixed(2));
    _note = TextEditingController(text: widget.transaction.note);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final amtText = _amount.text.trim();
    final amount = double.tryParse(amtText);
    if (amount == null) {
      setState(() => _error = '请输入有效的金额');
      return;
    }

    final tx = widget.transaction;
    context.read<AppProvider>().updateTransaction(tx.id, {
      'type': 'adjustment',
      'accountId': tx.accountId,
      'toAccountId': tx.toAccountId,
      'amount': amount,
      'category': tx.category,
      'date': tx.date.toIso8601String(),
      'note': _note.text.trim(),
    });
    Navigator.of(context).pop();
  }

  void _delete() {
    context.read<AppProvider>().deleteTransaction(widget.transaction.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 24),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('编辑校正记录',
                    style: FlowType.manrope(
                        size: 17, weight: FontWeight.w700, color: c.text)),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('✕', style: TextStyle(color: c.text2, fontSize: 15)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('⚠️ 注意：修改校正金额会直接导致对应账户的当前余额发生变化。',
                style: FlowType.manrope(size: 12, color: c.expense)),
            const SizedBox(height: 18),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('调整金额', style: FlowType.manrope(size: 12, color: c.muted)),
                const SizedBox(height: 6),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  style: FlowType.manrope(size: 15, color: c.text),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: FlowType.manrope(size: 15, color: c.muted),
                    errorText: _error,
                    filled: true,
                    fillColor: c.surface2,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.accent),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('备注说明', style: FlowType.manrope(size: 12, color: c.muted)),
                const SizedBox(height: 6),
                TextField(
                  controller: _note,
                  style: FlowType.manrope(size: 15, color: c.text),
                  decoration: InputDecoration(
                    hintText: '添加备注...',
                    hintStyle: FlowType.manrope(size: 15, color: c.muted),
                    filled: true,
                    fillColor: c.surface2,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: c.accent),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _delete,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: c.expense.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: c.expense.withOpacity(0.3)),
                      ),
                      child: Text('删除',
                          style: FlowType.manrope(
                              size: 15,
                              weight: FontWeight.w700,
                              color: c.expense)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _save,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c.accent, c.accent2]),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text('保存修改',
                          style: FlowType.manrope(
                              size: 15, weight: FontWeight.w700, color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
