import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../constants.dart';
import '../utils/responsive.dart';

const _uuid = Uuid();

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filterType = 'all';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;
    final allTransactions = provider.transactions;
    
    final transactions = _filterType == 'all'
        ? allTransactions
        : allTransactions.where((t) {
            if (_filterType == 'income') return t.type == TransactionType.income;
            if (_filterType == 'expense') return t.type == TransactionType.expense;
            if (_filterType == 'transfer') return t.type == TransactionType.transfer;
            return true;
          }).toList();

    final isDesktop = Responsive.isDesktop(context);

    return Scaffold(
      body: Column(
        children: [
          // 筛选栏
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'all', label: Text('全部')),
                      ButtonSegment(value: 'income', label: Text('收入')),
                      ButtonSegment(value: 'expense', label: Text('支出')),
                      ButtonSegment(value: 'transfer', label: Text('转账')),
                    ],
                    selected: {_filterType},
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() => _filterType = newSelection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
          
          // 交易列表
          Expanded(
            child: transactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text('暂无交易记录', style: TextStyle(fontSize: 18, color: Colors.grey)),
                        if (accounts.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () => _showTransactionDialog(context),
                            icon: const Icon(Icons.add),
                            label: const Text('创建第一笔交易'),
                          ),
                        ],
                      ],
                    ),
                  )
                : isDesktop
                    ? _buildDesktopTable(transactions, accounts)
                    : _buildMobileList(transactions, accounts, provider),
          ),
        ],
      ),
      floatingActionButton: accounts.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () => _showTransactionDialog(context),
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildDesktopTable(List transactions, List accounts) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.grey.shade50),
          columns: const [
            DataColumn(label: Text('类型', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('分类', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('账户', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('日期', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('金额', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('备注', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('操作', style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: transactions.map<DataRow>((tx) {
            final account = accounts.firstWhere((a) => a.id == tx.accountId);
            return DataRow(
              cells: [
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tx.type == TransactionType.income
                            ? Icons.arrow_downward
                            : tx.type == TransactionType.expense
                                ? Icons.arrow_upward
                                : Icons.swap_horiz,
                        color: tx.type == TransactionType.income
                            ? Colors.green
                            : tx.type == TransactionType.expense
                                ? Colors.red
                                : Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tx.type == TransactionType.income
                            ? '收入'
                            : tx.type == TransactionType.expense
                                ? '支出'
                                : '转账',
                      ),
                    ],
                  ),
                ),
                DataCell(Text(tx.category)),
                DataCell(Text(account.name)),
                DataCell(Text(DateFormat('yyyy-MM-dd').format(tx.date))),
                DataCell(
                  Text(
                    '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: tx.type == TransactionType.income
                          ? Colors.green
                          : tx.type == TransactionType.expense
                              ? Colors.red
                              : Colors.blue,
                    ),
                  ),
                ),
                DataCell(Text(tx.note ?? '-')),
                DataCell(
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                    onPressed: () => _confirmDelete(context, tx.id),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildMobileList(List transactions, List accounts, provider) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final tx = transactions[index];
        final account = accounts.firstWhere((a) => a.id == tx.accountId);
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tx.type == TransactionType.income
                    ? Colors.green.shade50
                    : tx.type == TransactionType.expense
                        ? Colors.red.shade50
                        : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                tx.type == TransactionType.income
                    ? Icons.arrow_downward
                    : tx.type == TransactionType.expense
                        ? Icons.arrow_upward
                        : Icons.swap_horiz,
                color: tx.type == TransactionType.income
                    ? Colors.green
                    : tx.type == TransactionType.expense
                        ? Colors.red
                        : Colors.blue,
              ),
            ),
            title: Text(
              tx.category,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${account.name} • ${DateFormat('yyyy-MM-dd').format(tx.date)}'),
            trailing: Text(
              '${tx.type == TransactionType.income ? '+' : tx.type == TransactionType.expense ? '-' : ''}¥${tx.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: tx.type == TransactionType.income
                    ? Colors.green
                    : tx.type == TransactionType.expense
                        ? Colors.red
                        : Colors.blue,
              ),
            ),
            onLongPress: () => _confirmDelete(context, tx.id),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, String txId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除交易'),
        content: const Text('确定要删除这笔交易吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<AppProvider>().deleteTransaction(txId);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  void _showTransactionDialog(BuildContext context) {
    final provider = context.read<AppProvider>();
    final accounts = provider.accounts;
    
    TransactionType selectedType = TransactionType.expense;
    String selectedAccountId = accounts[0].id;
    String? selectedToAccountId;
    final amountController = TextEditingController();
    String selectedCategory = AppConstants.categories['EXPENSE']![0];
    DateTime selectedDate = DateTime.now();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('新增交易'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(value: TransactionType.expense, label: Text('支出')),
                    ButtonSegment(value: TransactionType.income, label: Text('收入')),
                    ButtonSegment(value: TransactionType.transfer, label: Text('转账')),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (Set<TransactionType> newSelection) {
                    setState(() {
                      selectedType = newSelection.first;
                      selectedCategory = selectedType == TransactionType.income
                          ? AppConstants.categories['INCOME']![0]
                          : AppConstants.categories['EXPENSE']![0];
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedAccountId,
                  decoration: InputDecoration(
                    labelText: selectedType == TransactionType.transfer ? '转出账户' : '记账账户',
                  ),
                  items: accounts.map((acc) {
                    return DropdownMenuItem(
                      value: acc.id,
                      child: Text('${acc.name} (¥${acc.balance.toStringAsFixed(2)})'),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedAccountId = value!),
                ),
                if (selectedType == TransactionType.transfer) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedToAccountId,
                    decoration: const InputDecoration(labelText: '转入账户'),
                    items: accounts.where((a) => a.id != selectedAccountId).map((acc) {
                      return DropdownMenuItem(
                        value: acc.id,
                        child: Text(acc.name),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => selectedToAccountId = value),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  decoration: const InputDecoration(labelText: '金额'),
                  keyboardType: TextInputType.number,
                ),
                if (selectedType != TransactionType.transfer) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(labelText: '分类'),
                    items: (selectedType == TransactionType.income
                            ? AppConstants.categories['INCOME']!
                            : AppConstants.categories['EXPENSE']!)
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (value) => setState(() => selectedCategory = value!),
                  ),
                ],
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('日期'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (date != null) setState(() => selectedDate = date);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(labelText: '备注（可选）'),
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
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0) return;

                provider.addTransaction(
                  Transaction(
                    id: _uuid.v4(),
                    accountId: selectedAccountId,
                    toAccountId: selectedToAccountId,
                    type: selectedType,
                    amount: amount,
                    category: selectedType == TransactionType.transfer
                        ? '内部转账'
                        : selectedCategory,
                    date: selectedDate,
                    note: noteController.text,
                  ),
                );
                Navigator.pop(context);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }
}
