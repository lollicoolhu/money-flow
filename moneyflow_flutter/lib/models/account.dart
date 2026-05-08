import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class Account {
  final String id;
  final String name;
  final String type;
  double balance;
  double? recordedBalance;
  final String color;
  final bool includeInTotal;

  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.recordedBalance,
    required this.color,
    this.includeInTotal = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'balance': balance,
        'recordedBalance': recordedBalance,
        'color': color,
        'includeInTotal': includeInTotal,
      };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
        id: json['id'] ?? _uuid.v4(),
        name: json['name'] ?? '',
        type: json['type'] ?? '',
        balance: (json['balance'] ?? 0).toDouble(),
        recordedBalance: json['recordedBalance']?.toDouble(),
        color: json['color'] ?? '#3B82F6',
        includeInTotal: json['includeInTotal'] ?? true,
      );
}
