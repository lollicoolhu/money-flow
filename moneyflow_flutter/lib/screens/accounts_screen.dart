import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/app_provider.dart';
import '../models/account.dart';
import '../constants.dart';

const _uuid = Uuid();

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final accounts = provider.accounts;

    return Scaffold(
      body: accounts.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_wallet, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text('暂无账户', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: accounts.length,
              itemBuilder: (context, index) {
                final account = accounts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Container(
                      width: 4,
                      color: _parseColor(account.color),
                    ),
                    title: Text(account.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(account.type),
                    trailing: Text(
                      '¥${account.balance.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _showAccountDialog(context, account: account),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAccountDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAccountDialog(BuildContext context, {Account? account}) {
    final nameController = TextEditingController(text: account?.name ?? '');
    String selectedType = account?.type ?? AppConstants.accountTypes[0];
    String selectedColor = account?.color ?? AppConstants.colors[0];
    final balanceController = TextEditingController(
      text: account?.balance.toString() ?? '0',
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(account == null ? '创建新账户' : '编辑账户'),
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
                  decoration: const InputDecoration(labelText: '初始余额'),
                  keyboardType: TextInputType.number,
                  enabled: account == null,
                ),
                const SizedBox(height: 16),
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
              ],
            ),
          ),
          actions: [
            if (account != null)
              TextButton(
                onPressed: () {
                  context.read<AppProvider>().deleteAccount(account.id);
                  Navigator.pop(context);
                },
                child: const Text('删除', style: TextStyle(color: Colors.red)),
              ),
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
                    ),
                  );
                } else {
                  context.read<AppProvider>().updateAccount(account.id, {
                    'name': nameController.text,
                    'type': selectedType,
                    'color': selectedColor,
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
