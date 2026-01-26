import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class Account {
  final String id;
  final String name;
  final String type;
  double balance;
  double? recordedBalance;
  final String color;
  final bool isShared;           // 是否共享账户
  final List<String> sharedWith; // 共享给哪些用户
  final String? owner;           // 账户所有者（可选，用于向后兼容）

  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.recordedBalance,
    required this.color,
    this.isShared = false,
    this.sharedWith = const [],
    this.owner,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'balance': balance,
    'recordedBalance': recordedBalance,
    'color': color,
    'isShared': isShared,
    'sharedWith': sharedWith,
    if (owner != null) 'owner': owner,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] ?? _uuid.v4(),
    name: json['name'] ?? '',
    type: json['type'] ?? '',
    balance: (json['balance'] ?? 0).toDouble(),
    recordedBalance: json['recordedBalance']?.toDouble(),
    color: json['color'] ?? '#3B82F6',
    isShared: json['isShared'] ?? false,
    sharedWith: json['sharedWith'] != null 
        ? List<String>.from(json['sharedWith'])
        : [],
    owner: json['owner'],
  );
}
