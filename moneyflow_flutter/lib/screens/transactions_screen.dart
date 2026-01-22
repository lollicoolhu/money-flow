import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import '../constants.dart';

const _uuid = Uuid();

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final transactions = provider.transactions;
    final accounts = provider.accounts;

    return Scaffold(
      body: transactions.isEmpty
          ? const Center(child: Text('暂无交易记录'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final tx = transactions[index];
                final account = accounts.firstWhere((a) => a.id == tx.accountId);
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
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
                    title: Text(tx.category),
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
                    onLongPress: () {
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
                                provider.deleteTransaction(tx.id);
                                Navigator.pop(context);
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              child: const Text('删除'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      floatingActionButton: accounts.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () => _showTransactionDialog(context),
              child: const Icon(Icons.add),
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
