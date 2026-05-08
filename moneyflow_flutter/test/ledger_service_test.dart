import 'package:flutter_test/flutter_test.dart';
import 'package:moneyflow_flutter/models/account.dart';
import 'package:moneyflow_flutter/models/transaction.dart';
import 'package:moneyflow_flutter/models/transaction_type.dart';
import 'package:moneyflow_flutter/services/ledger_service.dart';

void main() {
  group('LedgerService', () {
    test('applies income, expense, and transfer balances', () {
      final accounts = [
        _account('cash', 100),
        _account('bank', 50),
      ];

      final afterIncome = LedgerService.applyTransaction(
        accounts,
        _transaction(
          accountId: 'cash',
          type: TransactionType.income,
          amount: 20,
        ),
      );
      expect(_balance(afterIncome, 'cash'), 120);

      final afterExpense = LedgerService.applyTransaction(
        afterIncome,
        _transaction(
          accountId: 'cash',
          type: TransactionType.expense,
          amount: 30,
        ),
      );
      expect(_balance(afterExpense, 'cash'), 90);

      final afterTransfer = LedgerService.applyTransaction(
        afterExpense,
        _transaction(
          accountId: 'cash',
          toAccountId: 'bank',
          type: TransactionType.transfer,
          amount: 10,
        ),
      );
      expect(_balance(afterTransfer, 'cash'), 80);
      expect(_balance(afterTransfer, 'bank'), 60);
    });

    test('reverses and replaces transactions', () {
      final accounts = [
        _account('cash', 100),
        _account('bank', 50),
      ];
      final oldTransaction = _transaction(
        accountId: 'cash',
        type: TransactionType.expense,
        amount: 20,
      );
      final newTransaction = _transaction(
        accountId: 'cash',
        toAccountId: 'bank',
        type: TransactionType.transfer,
        amount: 15,
      );

      final withOld = LedgerService.applyTransaction(accounts, oldTransaction);
      final replaced = LedgerService.replaceTransaction(
        withOld,
        oldTransaction: oldTransaction,
        newTransaction: newTransaction,
      );

      expect(_balance(replaced, 'cash'), 85);
      expect(_balance(replaced, 'bank'), 65);
    });

    test('preserves includeInTotal when updating account fields', () {
      final updated = LedgerService.updateAccount(
        _account('cash', 100, includeInTotal: false),
        {'name': 'Pocket Cash'},
      );

      expect(updated.name, 'Pocket Cash');
      expect(updated.includeInTotal, isFalse);
    });

    test('settles recorded balances and creates adjustment transactions', () {
      final accounts = [
        _account('cash', 100, recordedBalance: 95),
        _account('bank', 50, recordedBalance: 70),
      ];

      final result = LedgerService.settleAll(accounts, DateTime(2026, 5, 8));

      expect(_balance(result.accounts, 'cash'), 95);
      expect(_balance(result.accounts, 'bank'), 70);
      expect(
          result.accounts.every((account) => account.recordedBalance == null),
          isTrue);
      expect(result.transactions, hasLength(2));
      expect(
          result.transactions
              .every((tx) => tx.type == TransactionType.adjustment),
          isTrue);
      expect(result.transactions.every((tx) => tx.category == '金额修正'), isTrue);
      expect(result.transactions.map((tx) => tx.amount), contains(-5));
      expect(result.transactions.map((tx) => tx.amount), contains(20));
      expect(result.transactions.first.date, DateTime(2026, 5, 31));
    });
  });
}

Account _account(
  String id,
  double balance, {
  double? recordedBalance,
  bool includeInTotal = true,
}) {
  return Account(
    id: id,
    name: id,
    type: 'cash',
    balance: balance,
    recordedBalance: recordedBalance,
    color: '#000000',
    includeInTotal: includeInTotal,
  );
}

Transaction _transaction({
  String accountId = 'cash',
  String? toAccountId,
  required TransactionType type,
  required double amount,
}) {
  return Transaction(
    id: '${accountId}_${type.name}_$amount',
    accountId: accountId,
    toAccountId: toAccountId,
    type: type,
    amount: amount,
    category: 'test',
    date: DateTime(2026, 5, 8),
    note: '',
  );
}

double _balance(List<Account> accounts, String id) {
  return accounts.firstWhere((account) => account.id == id).balance;
}
