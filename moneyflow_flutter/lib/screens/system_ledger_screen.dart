import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';

class SystemLedgerScreen extends StatelessWidget {
  const SystemLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final transactions = provider.transactions;
    final accounts = provider.accounts;

    final adjustments = transactions.where((t) =>
        t.category == '坏账/差额调整' || t.category == '余额同步').toList();

    double badDebtTotal = 0;
    double syncGainTotal = 0;

    for (var t in adjustments) {
      if (t.category == '坏账/差额调整') badDebtTotal += t.amount;
      if (t.category == '余额同步') syncGainTotal += t.amount;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '历史累计坏账',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '¥${badDebtTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '历史累计同步收益',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '¥${syncGainTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          '系统调账追溯流水',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        if (adjustments.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(Icons.check_circle, size: 64, color: Colors.green),
                  SizedBox(height: 16),
                  Text('尚无调账记录，您的账面非常精准'),
                ],
              ),
            ),
          )
        else
          ...adjustments.map((tx) {
            final account = accounts.firstWhere((a) => a.id == tx.accountId);
            final isLoss = tx.category == '坏账/差额调整';

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  isLoss ? Icons.trending_down : Icons.trending_up,
                  color: isLoss ? Colors.red : Colors.green,
                ),
                title: Text(account.name),
                subtitle: Text('${tx.category} • ${DateFormat('yyyy-MM-dd').format(tx.date)}'),
                trailing: Text(
                  '${isLoss ? '-' : '+'}¥${tx.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isLoss ? Colors.red : Colors.green,
                  ),
                ),
              ),
            );
          }).toList(),
      ],
    );
  }
}
