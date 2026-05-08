import 'package:uuid/uuid.dart';
import 'transaction_type.dart';

const _uuid = Uuid();

class Transaction {
  final String id;
  final String accountId;
  final String? toAccountId;
  final TransactionType type;
  final double amount;
  final String category;
  final DateTime date;
  final String note;

  Transaction({
    required this.id,
    required this.accountId,
    this.toAccountId,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'type': type.toJson(),
        'amount': amount,
        'category': category,
        'date': date.toIso8601String().split('T')[0],
        'note': note,
      };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
        id: json['id'] ?? _uuid.v4(),
        accountId: json['accountId'] ?? '',
        toAccountId: json['toAccountId'],
        type: TransactionType.fromJson(json['type'] ?? 'EXPENSE'),
        amount: (json['amount'] ?? 0).toDouble(),
        category: json['category'] ?? '',
        date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
        note: json['note'] ?? '',
      );

  bool get isSystemAdjustment =>
      type == TransactionType.adjustment ||
      category == '金额修正' ||
      category == '余额同步' ||
      category == '坏账/差额调整';

  double get signedAdjustmentAmount {
    if (type == TransactionType.adjustment) return amount;
    if (category == '余额同步') return amount;
    if (category == '坏账/差额调整') return -amount;
    return 0;
  }

  double get displayAmount =>
      isSystemAdjustment ? signedAdjustmentAmount.abs() : amount;
}
