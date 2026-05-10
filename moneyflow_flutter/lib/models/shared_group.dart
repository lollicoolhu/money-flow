class SharedGroup {
  final String groupId; // 虚拟账号名，如 "shared_alice_bob"
  final String salt; // 虚拟账号的 salt
  final List<String> members; // 成员列表
  final DateTime createdAt;
  final bool isVirtual; // 标记为虚拟账号

  SharedGroup({
    required this.groupId,
    required this.salt,
    required this.members,
    required this.createdAt,
    this.isVirtual = true,
  });

  Map<String, dynamic> toJson() => {
    'groupId': groupId,
    'salt': salt,
    'members': members,
    'createdAt': createdAt.toIso8601String(),
    'isVirtual': isVirtual,
  };

  factory SharedGroup.fromJson(Map<String, dynamic> json) => SharedGroup(
    groupId: json['groupId'] ?? '',
    salt: json['salt'] ?? '',
    members: json['members'] != null
        ? List<String>.from(json['members'])
        : [],
    createdAt: DateTime.parse(json['createdAt']),
    isVirtual: json['isVirtual'] ?? true,
  );

  SharedGroup copyWith({
    String? groupId,
    String? salt,
    List<String>? members,
    DateTime? createdAt,
    bool? isVirtual,
  }) {
    return SharedGroup(
      groupId: groupId ?? this.groupId,
      salt: salt ?? this.salt,
      members: members ?? this.members,
      createdAt: createdAt ?? this.createdAt,
      isVirtual: isVirtual ?? this.isVirtual,
    );
  }
}
