import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/app_provider.dart';
import '../models/account.dart';
import '../constants.dart';
import '../utils/responsive.dart';

const _uuid = Uuid();

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  Account? _recordingAccount;
  double _recordValue = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final transactions = provider.transactions;
    
    final pendingCount = accounts.where((a) => a.recordedBalance != null).length;

    // 显示记录余额对话框
    if (_recordingAccount != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          builder: (context) => _RecordBalanceDialog(
            account: _recordingAccount!,
            initialValue: _recordValue,
          ),
        ).then((_) {
          setState(() {
            _recordingAccount = null;
          });
        });
      });
    }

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
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                Row(
                  children: [
                    if (pendingCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ElevatedButton.icon(
                          onPressed: () => _showSettleConfirmDialog(context, provider),
                          icon: const Icon(Icons.check_circle, size: 18),
                          label: Text('月末结算 ($pendingCount)'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: () => _showAccountDialog(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('新建账户'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                        Icon(Icons.account_balance_wallet, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('暂无账户', style: TextStyle(fontSize: 18, color: Colors.grey)),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => _showAccountDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('创建第一个账户'),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: accounts.map((account) => 
                          _buildAccountCard(context, account, transactions, provider)
                        ).toList(),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, Account account, List transactions, AppProvider provider) {
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // 计算卡片宽度
    double cardWidth;
    if (isMobile) {
      cardWidth = MediaQuery.of(context).size.width - 32; // 全宽
    } else if (isTablet) {
      cardWidth = (MediaQuery.of(context).size.width - 48) / 2; // 2列
    } else {
      cardWidth = (MediaQuery.of(context).size.width - 80) / 3; // 3列
    }
    
    // 计算坏账和同步收益
    final badDebt = transactions
        .where((tx) => tx.accountId == account.id && tx.category == '坏账/差额调整')
        .fold<double>(0, (sum, tx) => sum + tx.amount);
    final syncGain = transactions
        .where((tx) => tx.accountId == account.id && tx.category == '余额同步')
        .fold<double>(0, (sum, tx) => sum + tx.amount);
    
    final isPending = account.recordedBalance != null;
    final diff = isPending ? (account.recordedBalance! - account.balance) : 0.0;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: isPending 
          ? (isDark ? Colors.amber.shade900.withOpacity(0.2) : Colors.amber.shade50)
          : null,
      child: InkWell(
        onTap: () => _showAccountDetailDialog(context, account, badDebt, syncGain, provider),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: cardWidth,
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
              // 标题行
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
                            color: Colors.grey.shade400,
                            fontWeight: FontWeight.bold,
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
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (account.isShared) ...[
                              const SizedBox(width: 6),
                              Tooltip(
                                message: '共享账户 (${account.sharedWith.join(", ")})',
                                child: Icon(
                                  Icons.people,
                                  size: 14,
                                  color: Colors.blue.shade400,
                                ),
                              ),
                            ],
                            if (isPending) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.amber,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // 桌面端显示操作按钮
                  if (!isMobile) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.calculate, size: 16),
                          onPressed: () {
                            setState(() {
                              _recordingAccount = account;
                              _recordValue = account.recordedBalance ?? account.balance;
                            });
                          },
                          tooltip: '校对实际余额',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 16,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit, size: 16),
                          onPressed: () => _showAccountDialog(context, account: account),
                          tooltip: '编辑账户',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 16),
                          onPressed: () => _confirmDelete(context, account, provider),
                          tooltip: '删除账户',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          iconSize: 16,
                          color: Colors.red,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              
              // 余额显示
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '¥${account.balance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: _parseColor(account.color),
                          ),
                        ),
                        // 显示记录金额和差额
                        if (isPending) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                '记录: ¥${account.recordedBalance!.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.amber.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '差额: ${diff > 0 ? '+' : ''}¥${diff.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: diff < 0 
                                      ? Colors.red 
                                      : diff > 0 
                                          ? Colors.green 
                                          : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 标签
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (badDebt > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            border: Border.all(color: Colors.red.shade100),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '坏账 -¥${badDebt.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade600,
                            ),
                          ),
                        ),
                      if (syncGain > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            border: Border.all(color: Colors.green.shade100),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '收益 +¥${syncGain.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade600,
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
          onRecordBalance: () {
            setState(() {
              _recordingAccount = account;
              _recordValue = account.recordedBalance ?? account.balance;
            });
          },
          onEdit: () => _showAccountDialog(context, account: account),
          onDelete: () => _confirmDelete(context, account, provider),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Account account, AppProvider provider) {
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
          TextButton(
            onPressed: () {
              provider.deleteAccount(account.id);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.red,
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
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('月末结算'),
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
                        title: const Text('选择结算月份'),
                        content: SizedBox(
                          height: 300,
                          width: 300,
                          child: StatefulBuilder(
                            builder: (context, setDialogState) => Column(
                              children: [
                                // 年份选择
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.chevron_left),
                                      onPressed: () {
                                        setDialogState(() {
                                          selectedMonth = DateTime(selectedMonth.year - 1, selectedMonth.month, 1);
                                        });
                                      },
                                    ),
                                    Text(
                                      '${selectedMonth.year}年',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chevron_right),
                                      onPressed: () {
                                        setDialogState(() {
                                          selectedMonth = DateTime(selectedMonth.year + 1, selectedMonth.month, 1);
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // 月份选择
                                Expanded(
                                  child: GridView.builder(
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 2,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                    itemCount: 12,
                                    itemBuilder: (context, index) {
                                      final month = index + 1;
                                      final isSelected = month == selectedMonth.month;
                                      
                                      return InkWell(
                                        onTap: () {
                                          setState(() {
                                            selectedMonth = DateTime(selectedMonth.year, month, 1);
                                          });
                                          Navigator.pop(context);
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: isSelected 
                                                ? Theme.of(context).primaryColor 
                                                : Colors.grey.shade200,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '$month月',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: isSelected 
                                                    ? Colors.white 
                                                    : Colors.black,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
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
                  setState(() {}); // 刷新显示选中的月份
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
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
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${selectedMonth.year}年${selectedMonth.month}月',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.calendar_today),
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
                    content: Text('${selectedMonth.year}年${selectedMonth.month}月结算完成'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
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
    final nameController = TextEditingController(text: account?.name ?? '');
    String selectedType = account?.type ?? AppConstants.accountTypes[0];
    String selectedColor = account?.color ?? AppConstants.colors[0];
    final balanceController = TextEditingController(
      text: account?.balance.toString() ?? '0',
    );
    bool isShared = account?.isShared ?? false;
    List<String> selectedUsers = List<String>.from(account?.sharedWith ?? []);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(account == null ? '创建新账户' : '编辑账户'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const Text('颜色', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppConstants.colors.map((color) {
                    return GestureDetector(
                      onTap: () => setState(() => selectedColor = color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _parseColor(color),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selectedColor == color ? Colors.black : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // 共享账户选项
                SwitchListTile(
                  title: const Text('共享账户'),
                  subtitle: const Text('与关联用户共同记账'),
                  value: isShared,
                  onChanged: provider.linkedUsers.isEmpty
                      ? null
                      : (value) {
                          setState(() {
                            isShared = value;
                            if (!value) {
                              selectedUsers.clear();
                            }
                          });
                        },
                  contentPadding: EdgeInsets.zero,
                ),
                if (provider.linkedUsers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 4),
                    child: Text(
                      '请先添加关联用户',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                if (isShared && provider.linkedUsers.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    '选择共享用户',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...provider.linkedUsers.map((username) {
                    final isSelected = selectedUsers.contains(username);
                    return CheckboxListTile(
                      title: Text(username),
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            selectedUsers.add(username);
                          } else {
                            selectedUsers.remove(username);
                          }
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    );
                  }),
                ],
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
                if (isShared && selectedUsers.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('共享账户至少需要选择一个用户'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                
                if (account == null) {
                  provider.addAccount(
                    Account(
                      id: _uuid.v4(),
                      name: nameController.text,
                      type: selectedType,
                      balance: double.tryParse(balanceController.text) ?? 0,
                      color: selectedColor,
                      isShared: isShared,
                      sharedWith: selectedUsers,
                      owner: provider.currentUser?.username,
                    ),
                  );
                } else {
                  provider.updateAccount(account.id, {
                    'name': nameController.text,
                    'type': selectedType,
                    'color': selectedColor,
                    'isShared': isShared,
                    'sharedWith': selectedUsers,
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
    return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
  }
}

// 账户详情页面
class _AccountDetailPage extends StatefulWidget {
  final Account account;
  final double badDebt;
  final double syncGain;
  final AppProvider provider;
  final VoidCallback onRecordBalance;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AccountDetailPage({
    required this.account,
    required this.badDebt,
    required this.syncGain,
    required this.provider,
    required this.onRecordBalance,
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
      currentAccount = widget.provider.accounts.firstWhere((a) => a.id == widget.account.id);
      
      // 重新计算坏账和收益
      final transactions = widget.provider.transactions;
      currentBadDebt = transactions
          .where((tx) => tx.accountId == currentAccount.id && tx.category == '坏账/差额调整')
          .fold<double>(0, (sum, tx) => sum + tx.amount);
      currentSyncGain = transactions
          .where((tx) => tx.accountId == currentAccount.id && tx.category == '余额同步')
          .fold<double>(0, (sum, tx) => sum + tx.amount);
    } catch (e) {
      // 如果账户被删除，关闭页面
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPending = currentAccount.recordedBalance != null;
    final diff = isPending ? (currentAccount.recordedBalance! - currentAccount.balance) : 0.0;
    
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
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate),
            onPressed: () {
              widget.onRecordBalance();
              // 操作完成后刷新数据
              setState(() {
                _refreshData();
              });
            },
            tooltip: '记录余额',
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              widget.onEdit();
              // 编辑完成后刷新数据
              setState(() {
                _refreshData();
              });
            },
            tooltip: '编辑',
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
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
                    TextButton(
                      onPressed: () {
                        widget.provider.deleteAccount(currentAccount.id);
                        Navigator.pop(context); // 关闭对话框
                        Navigator.pop(context); // 关闭详情页
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('删除'),
                    ),
                  ],
                ),
              );
            },
            tooltip: '删除',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 账户类型和余额
          Center(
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
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    currentAccount.type,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          
          // 详细信息卡片
          Card(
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
                  if (currentBadDebt > 0) ...[
                    const Divider(height: 24),
                    _buildInfoRow(
                      Icons.trending_down,
                      '历史累计坏账',
                      '¥${currentBadDebt.toStringAsFixed(2)}',
                      isDark,
                      valueColor: Colors.red,
                    ),
                  ],
                  if (currentSyncGain > 0) ...[
                    const Divider(height: 24),
                    _buildInfoRow(
                      Icons.trending_up,
                      '历史累计收益',
                      '¥${currentSyncGain.toStringAsFixed(2)}',
                      isDark,
                      valueColor: Colors.green,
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
                      valueColor: diff < 0 ? Colors.red : diff > 0 ? Colors.green : null,
                    ),
                  ],
                ],
              ),
            ),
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
    return Color(int.parse(hexColor.substring(1), radix: 16) + 0xFF000000);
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
    final recordValue = double.tryParse(_controller.text) ?? widget.initialValue;
    final diff = recordValue - widget.account.balance;

    return AlertDialog(
      title: const Text('记录实际余额'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '输入该账户当前的实际持有金额，差额将在月末结算时自动平摊为坏账或收益。',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Text('账户: ${widget.account.name}'),
          Text(
            '账面余额: ¥${widget.account.balance.toStringAsFixed(2)}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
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
              color: Colors.amber.shade50,
              border: Border.all(color: Colors.amber.shade100),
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
                    color: diff < 0 ? Colors.red.shade600 : Colors.green.shade600,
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
            context.read<AppProvider>().recordBalance(
              widget.account.id,
              recordValue,
            );
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('已记录实际余额')),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}
