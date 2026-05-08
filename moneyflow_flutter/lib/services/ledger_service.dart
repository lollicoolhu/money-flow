import '../models/account.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';

class LedgerService {
  static List<Account> applyTransaction(
    List<Account> accounts,
    Transaction transaction, {
    bool reverse = false,
  }) {
    return accounts.map((account) {
      final balance =
          _applyBalanceDelta(account, transaction, reverse: reverse);
      if (balance == account.balance) return account;

      return _copyAccount(
        account,
        balance: _roundMoney(balance),
      );
    }).toList();
  }

  static List<Account> replaceTransaction(
    List<Account> accounts, {
    required Transaction oldTransaction,
    required Transaction newTransaction,
  }) {
    final reverted = applyTransaction(accounts, oldTransaction, reverse: true);
    return applyTransaction(reverted, newTransaction);
  }

  static Account updateAccount(Account account, Map<String, dynamic> fields) {
    return _copyAccount(
      account,
      name: fields['name'] ?? account.name,
      type: fields['type'] ?? account.type,
      balance: fields['balance'] ?? account.balance,
      recordedBalance: fields.containsKey('recordedBalance')
          ? fields['recordedBalance']
          : account.recordedBalance,
      color: fields['color'] ?? account.color,
      includeInTotal: fields['includeInTotal'] ?? account.includeInTotal,
    );
  }

  static Account recordBalance(Account account, double newBalance) {
    return _copyAccount(account, recordedBalance: newBalance);
  }

  static SettlementResult settleAll(
      List<Account> accounts, DateTime settlementDate) {
    final lastDayOfMonth =
        DateTime(settlementDate.year, settlementDate.month + 1, 0);
    final newTransactions = <Transaction>[];
    final settledAccounts = <Account>[];

    for (final account in accounts) {
      final recordedBalance = account.recordedBalance;
      if (recordedBalance == null) {
        settledAccounts.add(account);
        continue;
      }

      final diff = _roundMoney(recordedBalance - account.balance);
      if (diff != 0) {
        newTransactions.add(Transaction(
          id: '${DateTime.now().microsecondsSinceEpoch}_${account.id}',
          accountId: account.id,
          type: TransactionType.adjustment,
          amount: diff,
          category: '金额修正',
          date: lastDayOfMonth,
          note: '系统自动修正',
        ));
      }

      settledAccounts.add(_copyAccount(
        account,
        balance: recordedBalance,
        recordedBalance: null,
      ));
    }

    return SettlementResult(
      accounts: settledAccounts,
      transactions: newTransactions,
    );
  }

  static double _applyBalanceDelta(
    Account account,
    Transaction transaction, {
    required bool reverse,
  }) {
    var delta = 0.0;

    if (account.id == transaction.accountId) {
      switch (transaction.type) {
        case TransactionType.expense:
          delta -= transaction.amount;
          break;
        case TransactionType.income:
          delta += transaction.amount;
          break;
        case TransactionType.transfer:
          delta -= transaction.amount;
          break;
        case TransactionType.adjustment:
          delta += transaction.amount;
          break;
      }
    }

    if (transaction.type == TransactionType.transfer &&
        account.id == transaction.toAccountId) {
      delta += transaction.amount;
    }

    if (reverse) delta = -delta;
    return account.balance + delta;
  }

  static Account _copyAccount(
    Account account, {
    String? name,
    String? type,
    double? balance,
    Object? recordedBalance = _sentinel,
    String? color,
    bool? includeInTotal,
  }) {
    return Account(
      id: account.id,
      name: name ?? account.name,
      type: type ?? account.type,
      balance: balance ?? account.balance,
      recordedBalance: identical(recordedBalance, _sentinel)
          ? account.recordedBalance
          : recordedBalance as double?,
      color: color ?? account.color,
      includeInTotal: includeInTotal ?? account.includeInTotal,
    );
  }

  static double _roundMoney(double value) =>
      double.parse(value.toStringAsFixed(2));
}

class SettlementResult {
  final List<Account> accounts;
  final List<Transaction> transactions;

  const SettlementResult({
    required this.accounts,
    required this.transactions,
  });
}

const Object _sentinel = Object();
