import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/app_provider.dart';
import '../models/account.dart';
import '../constants.dart';
import '../utils/responsive.dart';
import '../utils/amount_formatter.dart';
import '../theme/app_theme.dart';
import 'account_transactions_screen.dart';

const _uuid = Uuid();

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final transactions = provider.transactions;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final pendingCount =
        accounts.where((a) => a.recordedBalance != null).length;

    return Scaffold(
      body: Column(
        children: [
          // 顶部操作栏
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '资产账户',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.nearBlack,
                    fontFamily: 'Inter',
                  ),
                ),
                Row(
                  children: [
                    if (pendingCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _showSettleConfirmDialog(context, provider),
                          icon: const Icon(Icons.check_circle, size: 16),
                          label: Text('月末结算 ($pendingCount)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 0),
                            minimumSize: const Size(0, 40),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: () => _showAccountDialog(context),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('新建账户'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 0),
                        minimumSize: const Size(0, 40),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 账户列表
          Expanded(
            child: accounts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.account_balance_wallet,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('暂无账户',
                            style: TextStyle(fontSize: 18, color: Colors.grey)),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => _showAccountDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('创建第一个账户'),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.start,
                      children: accounts
                          .map((account) => _buildAccountCard(
                              context, account, transactions, provider))
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, Account account,
      List transactions, AppProvider provider) {
    final isMobile = Responsive.isMobile(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final double? cardWidth = isMobile ? null : 300.0;

    final badDebt = transactions
        .where((tx) =>
            tx.accountId == account.id &&
            tx.isSystemAdjustment &&
            tx.signedAdjustmentAmount < 0)
        .fold<double>(0, (sum, tx) => sum + tx.signedAdjustmentAmount.abs());
    final syncGain = transactions
        .where((tx) =>
            tx.accountId == account.id &&
            tx.isSystemAdjustment &&
            tx.signedAdjustmentAmount > 0)
        .fold<double>(0, (sum, tx) => sum + tx.signedAdjustmentAmount);

    final isPending = account.recordedBalance != null;
    final diff = isPending ? (account.recordedBalance! - account.balance) : 0.0;

    final cardBg = isDark ? const Color(0xFF1e201e) : Colors.white;
    final pendingBg = isDark
        ? AppColors.warningYellow.withOpacity(0.15)
        : AppColors.warningYellow.withOpacity(0.1);
    final textColor = isDark ? Colors.white : AppColors.nearBlack;
    final mutedColor = isDark ? AppColors.gray : AppColors.gray;
    final borderColor = isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor;

    return SizedBox(
      width: cardWidth,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: isPending
                  ? AppColors.warningYellow.withOpacity(0.5)
                  : borderColor,
              width: 1),
        ),
        color: isPending ? pendingBg : cardBg,
        child: InkWell(
          onTap: () => _showAccountDetailDialog(
              context, account, badDebt, syncGain, provider),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border(
                left: BorderSide(
                  color: _parseColor(account.color),
                  width: 4,
                ),
              ),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            account.type,
                            style: TextStyle(
                              fontSize: 10,
                              color: mutedColor,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  account.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                    fontFamily: 'Inter',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!account.includeInTotal) ...[
                                const SizedBox(width: 6),
                                Tooltip(
                                  message: '不计入总账',
                                  child: Icon(
                                    Icons.remove_circle_outline,
                                    size: 15,
                                    color: mutedColor,
                                  ),
                                ),
                              ],
                              if (isPending) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.warningYellow,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.calculate, size: 16),
                            onPressed: () {
                              _showRecordBalanceDialog(context, account);
                            },
                            tooltip: '校对实际余额',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            iconSize: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 16),
                            onPressed: () =>
                                _showAccountDialog(context, account: account),
                            tooltip: '编辑账户',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            iconSize: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 16),
                            onPressed: () =>
                                _confirmDelete(context, account, provider),
                            tooltip: '删除账户',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            iconSize: 16,
                            color: theme.colorScheme.error,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatAmount(context, account.balance),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: _parseColor(account.color),
                              fontFamily: 'Inter',
                            ),
                          ),
                          if (isPending) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '记录: ${formatAmount(context, account.recordedBalance!)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.warningYellow,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '差额: ${formatAmount(context, diff, showSign: true)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: diff < 0
                                        ? AppColors.dangerRed
                                        : diff > 0
                                            ? AppColors.positiveGreen
                                            : mutedColor,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (badDebt > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            margin: const EdgeInsets.only(bottom: 4),
                            decoration: BoxDecoration(
                              color: AppColors.dangerRed.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '调减 -¥${badDebt.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dangerRed,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        if (syncGain > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.positiveGreen.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '调增 +¥${syncGain.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.positiveGreen,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAccountDetailDialog(
    BuildContext context,
    Account account,
    double badDebt,
    double syncGain,
    AppProvider provider,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _AccountDetailPage(
          account: account,
          badDebt: badDebt,
          syncGain: syncGain,
          provider: provider,
          onEdit: () => _showAccountDialog(context, account: account),
          onDelete: () => _confirmDelete(context, account, provider),
        ),
      ),
    );
  }

  Future<void> _showRecordBalanceDialog(BuildContext context, Account account) {
    return showDialog(
      context: context,
      builder: (context) => _RecordBalanceDialog(
        account: account,
        initialValue: account.recordedBalance ?? account.balance,
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, Account account, AppProvider provider) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除账户"${account.name}"吗？相关的交易记录也会被删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteAccount(account.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              minimumSize: const Size(80, 40),
              shape: const StadiumBorder(),
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  void _showSettleConfirmDialog(BuildContext context, AppProvider provider) {
    final now = DateTime.now();
    DateTime selectedMonth = DateTime(now.year, now.month, 1);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('月末结算',
              style:
                  TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Inter')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('选择结算月份，系统将自动生成调账记录，将账面余额调整为记录余额。'),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  await showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('选择结算月份',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter')),
                        content: SizedBox(
                          height: 300,
                          width: 300,
                          child: StatefulBuilder(
                            builder: (context, setDialogState) {
                              final btnBg = isDark
                                  ? const Color(0xFF2a2c2a)
                                  : Colors.grey.shade100;
                              final borderColor = isDark
                                  ? const Color(0xFF2a2c2a)
                                  : AppColors.ringColor;
                              final textColor =
                                  isDark ? Colors.white : AppColors.nearBlack;
                              return Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.chevron_left),
                                        onPressed: () {
                                          setDialogState(() {
                                            selectedMonth = DateTime(
                                                selectedMonth.year - 1,
                                                selectedMonth.month,
                                                1);
                                          });
                                        },
                                      ),
                                      Text(
                                        '${selectedMonth.year}年',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.chevron_right),
                                        onPressed: () {
                                          setDialogState(() {
                                            selectedMonth = DateTime(
                                                selectedMonth.year + 1,
                                                selectedMonth.month,
                                                1);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Expanded(
                                    child: GridView.builder(
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        childAspectRatio: 2,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                      ),
                                      itemCount: 12,
                                      itemBuilder: (context, index) {
                                        final month = index + 1;
                                        final isSelected =
                                            month == selectedMonth.month;

                                        return InkWell(
                                          onTap: () {
                                            setState(() {
                                              selectedMonth = DateTime(
                                                  selectedMonth.year, month, 1);
                                            });
                                            Navigator.pop(context);
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? theme.colorScheme.primary
                                                  : btnBg,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isSelected
                                                    ? theme.colorScheme.primary
                                                    : borderColor,
                                                width: 1,
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                '$month月',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: isSelected
                                                      ? theme
                                                          .colorScheme.onPrimary
                                                      : textColor,
                                                  fontFamily: 'Inter',
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('取消'),
                          ),
                        ],
                      );
                    },
                  );
                  setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: isDark
                            ? const Color(0xFF2a2c2a)
                            : AppColors.ringColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '结算月份',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.gray,
                              fontFamily: 'Inter',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${selectedMonth.year}年${selectedMonth.month}月',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.calendar_today, color: AppColors.gray),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                provider.settleAll(selectedMonth);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '${selectedMonth.year}年${selectedMonth.month}月结算完成'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
                minimumSize: const Size(100, 40),
                shape: const StadiumBorder(),
              ),
              child: const Text('确认结算'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAccountDialog(BuildContext context, {Account? account}) {
    final provider = context.read<AppProvider>();
    final accountColors = List<String>.from(provider.accountColors);
    final theme = Theme.of(context);

    final nameController = TextEditingController(text: account?.name ?? '');
    String selectedType = account?.type ?? AppConstants.accountTypes[0];
    String selectedColor = account?.color ??
        (accountColors.isNotEmpty ? accountColors[0] : '#9fe870');
    bool includeInTotal = account?.includeInTotal ?? true;

    if (account != null && !accountColors.contains(selectedColor)) {
      accountColors.add(selectedColor);
    }

    final balanceController = TextEditingController(
      text: account?.balance.toString() ?? '0',
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            account == null ? '创建新账户' : '编辑账户',
            style: const TextStyle(
                fontWeight: FontWeight.w700, fontFamily: 'Inter'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: '账户名称'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: '账户类型'),
                  items: AppConstants.accountTypes.map((type) {
                    return DropdownMenuItem(value: type, child: Text(type));
                  }).toList(),
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: balanceController,
                  decoration: InputDecoration(
                    labelText: '初始余额',
                    enabled: account == null,
                    helperText: account != null ? '余额只能通过流水变动修改' : null,
                  ),
                  keyboardType: TextInputType.number,
                  enabled: account == null,
                ),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  value: includeInTotal,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('计入总账'),
                  subtitle: const Text('关闭后，该账户不参与总净资产和全局收支统计'),
                  onChanged: (value) => setState(() => includeInTotal = value),
                ),
                const SizedBox(height: 16),
                const Text('颜色',
                    style: TextStyle(fontSize: 12, fontFamily: 'Inter')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: accountColors.map((color) {
                    final isSelected = selectedColor == color;
                    return GestureDetector(
                      onTap: () => setState(() => selectedColor = color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _parseColor(color),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white.withOpacity(0.9),
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (account == null) {
                  context.read<AppProvider>().addAccount(
                        Account(
                          id: _uuid.v4(),
                          name: nameController.text,
                          type: selectedType,
                          balance: double.tryParse(balanceController.text) ?? 0,
                          color: selectedColor,
                          includeInTotal: includeInTotal,
                        ),
                      );
                } else {
                  context.read<AppProvider>().updateAccount(account.id, {
                    'name': nameController.text,
                    'type': selectedType,
                    'color': selectedColor,
                    'includeInTotal': includeInTotal,
                  });
                }
                Navigator.pop(context);
              },
              child: Text(account == null ? '创建' : '更新'),
            ),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String hexColor) {
    try {
      return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return Colors.grey;
    }
  }
}

// 账户详情页面
class _AccountDetailPage extends StatefulWidget {
  final Account account;
  final double badDebt;
  final double syncGain;
  final AppProvider provider;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AccountDetailPage({
    required this.account,
    required this.badDebt,
    required this.syncGain,
    required this.provider,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<_AccountDetailPage> {
  late Account currentAccount;
  late double currentBadDebt;
  late double currentSyncGain;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    // 从 provider 获取最新数据
    try {
      currentAccount =
          widget.provider.accounts.firstWhere((a) => a.id == widget.account.id);

      // 重新计算坏账和收益
      final transactions = widget.provider.transactions;
      currentBadDebt = transactions
          .where((tx) =>
              tx.accountId == currentAccount.id &&
              tx.isSystemAdjustment &&
              tx.signedAdjustmentAmount < 0)
          .fold<double>(0, (sum, tx) => sum + tx.signedAdjustmentAmount.abs());
      currentSyncGain = transactions
          .where((tx) =>
              tx.accountId == currentAccount.id &&
              tx.isSystemAdjustment &&
              tx.signedAdjustmentAmount > 0)
          .fold<double>(0, (sum, tx) => sum + tx.signedAdjustmentAmount);
    } catch (e) {
      // 如果账户被删除，关闭页面
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPending = currentAccount.recordedBalance != null;
    final diff = isPending
        ? (currentAccount.recordedBalance! - currentAccount.balance)
        : 0.0;
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _parseColor(currentAccount.color),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                currentAccount.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        // 移动端在 AppBar 显示操作按钮
        actions: isMobile
            ? [
                IconButton(
                  icon: const Icon(Icons.receipt_long),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AccountTransactionsScreen(
                          account: currentAccount,
                        ),
                      ),
                    );
                  },
                  tooltip: '查看流水',
                ),
                IconButton(
                  icon: const Icon(Icons.calculate),
                  onPressed: () async {
                    await _showRecordBalanceDialog();
                    if (mounted) setState(() => _refreshData());
                  },
                  tooltip: '记录余额',
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    widget.onEdit();
                    await Future.delayed(const Duration(milliseconds: 100));
                    if (mounted) setState(() => _refreshData());
                  },
                  tooltip: '编辑',
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _showDeleteDialog(context),
                  tooltip: '删除',
                ),
              ]
            : null,
      ),
      body: isMobile
          ? _buildMobileLayout(isDark, isPending, diff)
          : _buildDesktopLayout(isDark, isPending, diff),
    );
  }

  // 移动端布局 - 单列
  Widget _buildMobileLayout(bool isDark, bool isPending, double diff) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildAccountHeader(isDark),
        const SizedBox(height: 32),
        _buildInfoCard(isDark, isPending, diff),
      ],
    );
  }

  // 桌面端布局 - 左右分栏
  Widget _buildDesktopLayout(bool isDark, bool isPending, double diff) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 左侧 - 账户信息
        Expanded(
          flex: 2,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildAccountHeader(isDark),
              const SizedBox(height: 32),
              _buildInfoCard(isDark, isPending, diff),
            ],
          ),
        ),
        // 右侧 - 操作面板
        Container(
          width: 280,
          margin: const EdgeInsets.all(24),
          child: Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '操作',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildActionButton(
                    icon: Icons.receipt_long,
                    label: '查看流水',
                    color: Colors.purple,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AccountTransactionsScreen(
                            account: currentAccount,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildActionButton(
                    icon: Icons.calculate,
                    label: '校对实际余额',
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: () async {
                      await _showRecordBalanceDialog();
                      if (mounted) setState(() => _refreshData());
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildActionButton(
                    icon: Icons.edit,
                    label: '编辑账户',
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: () async {
                      widget.onEdit();
                      await Future.delayed(const Duration(milliseconds: 100));
                      if (mounted) setState(() => _refreshData());
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildActionButton(
                    icon: Icons.delete,
                    label: '删除账户',
                    color: Theme.of(context).colorScheme.error,
                    onPressed: () => _showDeleteDialog(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.5)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildAccountHeader(bool isDark) {
    return Center(
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _parseColor(currentAccount.color).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet,
              color: _parseColor(currentAccount.color),
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '¥${currentAccount.balance.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: _parseColor(currentAccount.color),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color:
                      isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300),
            ),
            child: Text(
              currentAccount.type,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
              ),
            ),
          ),
          if (!currentAccount.includeInTotal) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300,
                ),
              ),
              child: Text(
                '不计入总账',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(bool isDark, bool isPending, double diff) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '账户信息',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
              Icons.account_balance_wallet,
              '账户类型',
              currentAccount.type,
              isDark,
            ),
            const Divider(height: 24),
            _buildInfoRow(
              Icons.attach_money,
              '当前余额',
              '¥${currentAccount.balance.toStringAsFixed(2)}',
              isDark,
            ),
            const Divider(height: 24),
            _buildInfoRow(
              currentAccount.includeInTotal
                  ? Icons.account_balance
                  : Icons.remove_circle_outline,
              '总账计算',
              currentAccount.includeInTotal ? '计入总账' : '不计入总账',
              isDark,
            ),
            if (currentBadDebt > 0) ...[
              const Divider(height: 24),
              _buildInfoRow(
                Icons.trending_down,
                '历史累计调减',
                '¥${currentBadDebt.toStringAsFixed(2)}',
                isDark,
                valueColor: AppColors.dangerRed,
              ),
            ],
            if (currentSyncGain > 0) ...[
              const Divider(height: 24),
              _buildInfoRow(
                Icons.trending_up,
                '历史累计调增',
                '¥${currentSyncGain.toStringAsFixed(2)}',
                isDark,
                valueColor: AppColors.positiveGreen,
              ),
            ],
            if (isPending) ...[
              const Divider(height: 24),
              _buildInfoRow(
                Icons.edit_note,
                '记录余额',
                '¥${currentAccount.recordedBalance!.toStringAsFixed(2)}',
                isDark,
              ),
              const Divider(height: 24),
              _buildInfoRow(
                Icons.compare_arrows,
                '预期差额',
                '${diff > 0 ? '+' : ''}¥${diff.toStringAsFixed(2)}',
                isDark,
                valueColor: diff < 0
                    ? AppColors.dangerRed
                    : diff > 0
                        ? AppColors.positiveGreen
                        : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showRecordBalanceDialog() {
    return showDialog(
      context: context,
      builder: (context) => _RecordBalanceDialog(
        account: currentAccount,
        initialValue: currentAccount.recordedBalance ?? currentAccount.balance,
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除账户"${currentAccount.name}"吗？相关的交易记录也会被删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.provider.deleteAccount(currentAccount.id);
              Navigator.pop(context); // 关闭对话框
              Navigator.pop(context); // 关闭详情页
            },
            style: ElevatedButton.styleFrom(
              foregroundColor: theme.colorScheme.onError,
              backgroundColor: theme.colorScheme.error,
              shape: const StadiumBorder(),
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    bool isDark, {
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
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
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? (isDark ? Colors.white : Colors.black),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _parseColor(String hexColor) {
    try {
      return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
    } catch (e) {
      return Colors.grey;
    }
  }
}

// 记录余额对话框 - 作为独立的 Widget
class _RecordBalanceDialog extends StatefulWidget {
  final Account account;
  final double initialValue;

  const _RecordBalanceDialog({
    required this.account,
    required this.initialValue,
  });

  @override
  State<_RecordBalanceDialog> createState() => _RecordBalanceDialogState();
}

class _RecordBalanceDialogState extends State<_RecordBalanceDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recordValue =
        double.tryParse(_controller.text) ?? widget.initialValue;
    final diff = recordValue - widget.account.balance;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      title: const Text('记录实际余额'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '输入该账户当前的实际持有金额，差额将在月末结算时自动平摊为坏账或收益。',
            style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Text('账户: ${widget.account.name}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(
            '账面余额: ¥${widget.account.balance.toStringAsFixed(2)}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: '实际余额',
              prefixText: '¥',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  isDark ? Colors.amber.withOpacity(0.1) : Colors.amber.shade50,
              border: Border.all(
                  color: isDark
                      ? Colors.amber.withOpacity(0.3)
                      : Colors.amber.shade100),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '预期结算差额:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                Text(
                  '¥${diff.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: diff < 0
                        ? AppColors.dangerRed
                        : AppColors.positiveGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () {
            final messenger = ScaffoldMessenger.of(context);
            context.read<AppProvider>().recordBalance(
                  widget.account.id,
                  recordValue,
                );
            Navigator.pop(context);
            messenger.showSnackBar(
              const SnackBar(content: Text('已记录实际余额')),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}
