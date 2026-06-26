import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../providers/app_provider.dart';
import '../../models/account.dart';
import '../../constants.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';
import '../../widgets/flow/flow_widgets.dart';
import '../../widgets/flow/password_prompt.dart';

class FlowAccountsScreen extends StatelessWidget {
  const FlowAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final hide = provider.hideAmounts;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final accounts = provider.accounts;
    final assets = accounts
        .where((a) => a.balance > 0)
        .fold<double>(0, (s, a) => s + a.balance);
    final maxAbs = accounts.isEmpty
        ? 1.0
        : accounts
            .map((a) => a.balance.abs())
            .fold<double>(0.0, (m, v) => v > m ? v : m);

    final cardH = isMobile ? 212.0 : 340.0;
    final crossAxisCount = isMobile ? 2 : null;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        FlowSectionHeader(
          caption: 'RESERVOIRS',
          title: '账户水库',
          subtitle: '液面高度 = 相对余额 · 总资产 ${FlowFormat.amount(assets, hide: hide)}',
          titleSize: isMobile ? 28 : 40,
          trailing: FlowPillButton(
            label: '＋ 添加账户',
            onTap: () => _showAddAccount(context),
          ),
        ),
        const SizedBox(height: 26),
        if (accounts.isEmpty)
          _empty(c)
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: accounts.length,
            gridDelegate: crossAxisCount != null
                ? SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: cardH,
                  )
                : SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 240,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: cardH,
                  ),
            itemBuilder: (ctx, i) => _ReservoirCard(
              account: accounts[i],
              maxAbs: maxAbs,
              hide: hide,
              height: cardH,
              onTap: () => _showAccountActions(context, accounts[i]),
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
            Text('🏦', style: TextStyle(fontSize: 40, color: c.muted)),
            const SizedBox(height: 12),
            Text('还没有账户', style: FlowType.manrope(size: 15, color: c.text2)),
            const SizedBox(height: 4),
            Text('点击右上角「添加账户」创建第一个水库',
                style: FlowType.manrope(size: 12, color: c.muted)),
          ],
        ),
      ),
    );
  }

  void _showAddAccount(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AccountEditorSheet(),
    );
  }

  void _showAccountActions(BuildContext context, Account account) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AccountEditorSheet(account: account),
    );
  }
}

class _ReservoirCard extends StatelessWidget {
  final Account account;
  final double maxAbs;
  final bool hide;
  final double height;
  final VoidCallback onTap;

  const _ReservoirCard({
    required this.account,
    required this.maxAbs,
    required this.hide,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final color = flowParseHex(account.color);
    final neg = account.balance < 0;
    final fillFrac = (account.balance.abs() / (maxAbs <= 0 ? 1 : maxAbs)) *
            0.78 +
        0.08;
    final initial =
        account.name.isNotEmpty ? account.name.characters.first : '账';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.border),
          ),
          child: Stack(
            children: [
              // water fill
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: height * fillFrac.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        color.withOpacity(0.38),
                        color.withOpacity(0.16),
                      ],
                    ),
                    border: Border(top: BorderSide(color: color, width: 2)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            initial,
                            style: FlowType.grotesk(
                                size: 16,
                                weight: FontWeight.w700,
                                color: color),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(account.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FlowType.manrope(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: c.text)),
                              Text(account.type,
                                  style: FlowType.manrope(
                                      size: 11, color: c.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(neg ? '当前欠款' : '可用余额',
                        style: FlowType.manrope(size: 11, color: c.muted)),
                    const SizedBox(height: 3),
                    Text(
                      FlowFormat.amount(account.balance, hide: hide),
                      style: FlowType.grotesk(
                        size: 25,
                        weight: FontWeight.w700,
                        color: neg ? c.expense : c.text,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to create or edit an account.
class _AccountEditorSheet extends StatefulWidget {
  final Account? account;
  const _AccountEditorSheet({this.account});

  @override
  State<_AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<_AccountEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _balance;
  late String _type;
  late String _color;

  bool get _isEdit => widget.account != null;

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    _name = TextEditingController(text: a?.name ?? '');
    _balance = TextEditingController(
        text: a != null ? a.balance.toStringAsFixed(2) : '');
    _type = a?.type ?? AppConstants.accountTypes.first;
    _color = a?.color ?? AppConstants.colors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final balance = double.tryParse(_balance.text.trim()) ?? 0;

    if (_isEdit) {
      final acc = widget.account!;
      final balanceChanged = (balance - acc.balance).abs() > 0.001;
      // 改余额属敏感操作：需密码校验，且差额记入流水（替代月底反推矫正）
      if (balanceChanged) {
        final ok = await requirePassword(context,
            title: '修改余额', subtitle: '修改账户余额需要验证登录密码');
        if (!ok) return;
      }
      // 资料字段（名称/类型/颜色）直接更新，不动余额
      provider.updateAccount(acc.id, {
        'name': name,
        'type': _type,
        'color': _color,
      });
      // 余额变动通过 adjustment 流水记录落地
      if (balanceChanged) {
        provider.adjustBalance(acc.id, balance, note: '手动修改余额');
      }
    } else {
      // 新账户的初始余额视为开户余额，无需密码 / 流水
      provider.addAccount(Account(
        id: const Uuid().v4(),
        name: name,
        type: _type,
        balance: balance,
        color: _color,
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await requirePassword(context,
        title: '删除账户', subtitle: '删除账户及其流水需要验证登录密码');
    if (!ok) return;
    if (!mounted) return;
    context.read<AppProvider>().deleteAccount(widget.account!.id);
    if (mounted) Navigator.of(context).pop();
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
                Text(_isEdit ? '编辑账户' : '添加账户',
                    style: FlowType.manrope(
                        size: 17, weight: FontWeight.w700, color: c.text)),
                _closeBtn(c),
              ],
            ),
            const SizedBox(height: 18),
            _field(c, _name, '账户名称', '如:招商银行'),
            const SizedBox(height: 12),
            _field(c, _balance, '当前余额', '0.00',
                keyboard:
                    const TextInputType.numberWithOptions(decimal: true, signed: true)),
            const SizedBox(height: 16),
            Text('账户类型',
                style: FlowType.manrope(size: 12, color: c.muted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.accountTypes
                  .map((t) => _chip(c, t, _type == t,
                      () => setState(() => _type = t)))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Text('颜色', style: FlowType.manrope(size: 12, color: c.muted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AppConstants.colors.map((hex) {
                final selected = _color == hex;
                final col = flowParseHex(hex);
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: col,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? c.text : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                if (_isEdit) ...[
                  Expanded(
                    child: _secondaryBtn(c, '删除', c.expense, _delete),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: _primaryBtn(c, _isEdit ? '保存修改' : '创建账户', _save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _closeBtn(FlowColors c) => GestureDetector(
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
      );

  Widget _field(FlowColors c, TextEditingController ctrl, String label,
      String hint,
      {TextInputType? keyboard}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: FlowType.manrope(size: 12, color: c.muted)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          style: FlowType.manrope(size: 15, color: c.text),
          decoration: InputDecoration(
            hintText: hint,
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
    );
  }

  Widget _chip(FlowColors c, String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? c.accent : c.surface2,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: on ? c.accent : c.border),
        ),
        child: Text(
          label,
          style: FlowType.manrope(
            size: 13,
            weight: FontWeight.w600,
            color: on ? Colors.white : c.text2,
          ),
        ),
      ),
    );
  }

  Widget _primaryBtn(FlowColors c, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [c.accent, c.accent2]),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(label,
            style: FlowType.manrope(
                size: 15, weight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  Widget _secondaryBtn(
      FlowColors c, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(label,
            style: FlowType.manrope(
                size: 15, weight: FontWeight.w700, color: color)),
      ),
    );
  }
}
