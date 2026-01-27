import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class Account {
  final String id;
  final String name;
  final String type;
  double balance;
  double? recordedBalance;
  final String color;
  final String createdBy;       // 创建者用户名（必填）
  final DateTime createdAt;     // 创建时间

  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.recordedBalance,
    required this.color,
    String? createdBy,
    DateTime? createdAt,
  }) : createdBy = createdBy ?? 'unknown',
       createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'balance': balance,
    'recordedBalance': recordedBalance,
    'color': color,
    'createdBy': createdBy,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] ?? _uuid.v4(),
    name: json['name'] ?? '',
    type: json['type'] ?? '',
    balance: (json['balance'] ?? 0).toDouble(),
    recordedBalance: json['recordedBalance']?.toDouble(),
    color: json['color'] ?? '#3B82F6',
    createdBy: json['createdBy'] ?? 'unknown',
    createdAt: json['createdAt'] != null 
        ? DateTime.parse(json['createdAt'])
        : DateTime.now(),
  );

  Account copyWith({
    String? id,
    String? name,
    String? type,
    double? balance,
    double? recordedBalance,
    String? color,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      recordedBalance: recordedBalance ?? this.recordedBalance,
      color: color ?? this.color,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
