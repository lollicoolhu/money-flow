import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../providers/app_provider.dart';
import '../../models/account.dart';
import '../../models/transaction.dart';
import '../../models/transaction_type.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';

/// The "记一笔" sheet: type tabs, amount keypad, category chips and account
/// pickers. Mirrors the design's add modal, extended with account selection so
/// records persist against a real account.
class AddTransactionSheet extends StatefulWidget {
  /// 传入已有交易则进入编辑模式（查看 / 修改 / 删除）。
  final Transaction? existing;
  const AddTransactionSheet({super.key, this.existing});

  static const _systemCats = {'坏账/差额调整', '余额同步', '金额修正', '余额修正'};

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  String _type = 'expense'; // expense | income | transfer
  String _amount = '';
  String? _category;
  String? _accountId;
  String? _toAccountId;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _type = ex.type == TransactionType.income
          ? 'income'
          : ex.type == TransactionType.transfer
              ? 'transfer'
              : 'expense';
      _amount = _fmtAmount(ex.amount);
      _category = ex.category;
      _accountId = ex.accountId;
      _toAccountId = ex.toAccountId;
    }
  }

  String _fmtAmount(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  void _press(String k) {
    var a = _amount;
    if (k == '⌫') {
      a = a.isNotEmpty ? a.substring(0, a.length - 1) : a;
    } else if (k == '.') {
      if (!a.contains('.') && a.isNotEmpty) {
        a += '.';
      } else if (a.isEmpty) {
        a = '0.';
      }
    } else {
      if (a.contains('.') && a.split('.')[1].length >= 2) return;
      if (a.replaceAll('.', '').length >= 8) return;
      a = (a == '0' ? '' : a) + k;
    }
    setState(() => _amount = a);
  }

  List<String> _categories(AppProvider p) {
    final list =
        _type == 'income' ? p.incomeCategories : p.expenseCategories;
    return list.where((cat) => !AddTransactionSheet._systemCats.contains(cat)).toList();
  }

  void _save(AppProvider p, FlowColors c) {
    final amount = double.tryParse(_amount) ?? 0;
    if (amount <= 0) {
      _toast('请输入金额');
      return;
    }
    final accountId = _accountId ?? (p.accounts.isNotEmpty ? p.accounts.first.id : null);
    if (accountId == null) {
      _toast('请先创建账户');
      return;
    }
    final type = _type == 'income'
        ? TransactionType.income
        : _type == 'transfer'
            ? TransactionType.transfer
            : TransactionType.expense;

    String category;
    String? toAccountId;
    if (_type == 'transfer') {
      toAccountId = _toAccountId ??
          p.accounts.firstWhere((a) => a.id != accountId,
              orElse: () => p.accounts.first).id;
      if (toAccountId == accountId) {
        _toast('转入和转出账户不能相同');
        return;
      }
      category = '转账';
    } else {
      final cats = _categories(p);
      category = _category ?? (cats.isNotEmpty ? cats.first : '其他');
    }

    if (_isEdit) {
      p.updateTransaction(widget.existing!.id, {
        'type': _type,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'amount': amount,
        'category': category,
        'date': widget.existing!.date.toIso8601String(),
        'note': widget.existing!.note,
      });
    } else {
      p.addTransaction(Transaction(
        id: const Uuid().v4(),
        accountId: accountId,
        toAccountId: toAccountId,
        type: type,
        amount: amount,
        category: category,
        date: DateTime.now(),
        note: '',
      ));
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete(AppProvider p) async {
    final c = FlowColors.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        title: Text('删除这笔记录？',
            style: FlowType.manrope(
                size: 16, weight: FontWeight.w700, color: c.text)),
        content: Text('删除后将从流水中移除，并回滚对账户余额的影响。',
            style: FlowType.manrope(size: 13, color: c.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('取消', style: TextStyle(color: c.text2)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('删除', style: TextStyle(color: c.expense)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      p.deleteTransaction(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final p = context.watch<AppProvider>();
    final accounts = p.accounts;

    final amtColor = _type == 'expense'
        ? c.expense
        : _type == 'income'
            ? c.income
            : c.accent;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 24),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.border),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isEdit ? '编辑记录' : '记一笔',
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
                      child:
                          Text('✕', style: TextStyle(color: c.text2, fontSize: 15)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // type tabs
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _typeTab(c, '支出', 'expense'),
                    _typeTab(c, '收入', 'income'),
                    _typeTab(c, '转账', 'transfer'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // amount
              Center(
                child: Column(
                  children: [
                    Text('金额', style: FlowType.manrope(size: 12, color: c.muted)),
                    const SizedBox(height: 2),
                    Text(
                      '¥${_amount.isEmpty ? '0' : _amount}',
                      style: FlowType.grotesk(
                          size: 44, weight: FontWeight.w700, color: amtColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // categories or transfer account picker
              if (_type == 'transfer')
                _transferPickers(c, accounts)
              else ...[
                _accountPicker(c, accounts, '账户', _accountId,
                    (id) => setState(() => _accountId = id)),
                const SizedBox(height: 12),
                _categoryChips(c, _categories(p)),
              ],
              const SizedBox(height: 6),
              // keypad
              _keypad(c),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_isEdit) ...[
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _delete(p),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            color: c.expense.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(15),
                            border:
                                Border.all(color: c.expense.withOpacity(0.3)),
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
                  ],
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () => _save(p, c),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          gradient:
                              LinearGradient(colors: [c.accent, c.accent2]),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(_isEdit ? '保存修改' : '保存记录',
                            style: FlowType.manrope(
                                size: 15,
                                weight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeTab(FlowColors c, String label, String key) {
    final on = _type == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = key;
          _category = null;
        }),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: on ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(label,
              style: FlowType.manrope(
                  size: 14,
                  weight: FontWeight.w700,
                  color: on ? Colors.white : c.muted)),
        ),
      ),
    );
  }

  Widget _accountPicker(FlowColors c, List<Account> accounts, String label,
      String? selected, ValueChanged<String> onPick) {
    final effective = selected ??
        (accounts.isNotEmpty ? accounts.first.id : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FlowType.manrope(size: 12, color: c.muted)),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: accounts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final a = accounts[i];
              final on = a.id == effective;
              final col = flowParseHex(a.color);
              return GestureDetector(
                onTap: () => onPick(a.id),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: on ? col.withOpacity(0.18) : c.surface2,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: on ? col : c.border),
                  ),
                  child: Text(a.name,
                      style: FlowType.manrope(
                          size: 13,
                          weight: FontWeight.w600,
                          color: on ? col : c.text2)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _transferPickers(FlowColors c, List<Account> accounts) {
    return Column(
      children: [
        _accountPicker(c, accounts, '从账户', _accountId,
            (id) => setState(() => _accountId = id)),
        const SizedBox(height: 12),
        _accountPicker(c, accounts, '到账户', _toAccountId,
            (id) => setState(() => _toAccountId = id)),
      ],
    );
  }

  Widget _categoryChips(FlowColors c, List<String> cats) {
    final effective = _category ?? (cats.isNotEmpty ? cats.first : null);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final name = cats[i];
          final on = name == effective;
          return GestureDetector(
            onTap: () => setState(() => _category = name),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: on ? c.accent : c.surface2,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: on ? c.accent : c.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(FlowCategoryMeta.of(name).icon,
                      style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 6),
                  Text(name,
                      style: FlowType.manrope(
                          size: 13,
                          weight: FontWeight.w600,
                          color: on ? Colors.white : c.text2)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _keypad(FlowColors c) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 9,
      crossAxisSpacing: 9,
      childAspectRatio: 1.9,
      children: keys.map((k) {
        return GestureDetector(
          onTap: () => _press(k),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surface2,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: c.border),
            ),
            child: Text(k,
                style: FlowType.grotesk(
                    size: 19, weight: FontWeight.w600, color: c.text)),
          ),
        );
      }).toList(),
    );
  }
}
