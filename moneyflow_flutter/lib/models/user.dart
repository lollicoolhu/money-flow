class User {
  final String username;
  final String salt;
  final List<String> linkedUsers; // 关联用户列表（已废弃，保留兼容性）
  
  // 共享组相关字段
  final String? sharedGroupId; // 所属的共享组ID（虚拟账号名）
  final String? encryptedGroupCredentials; // 加密的虚拟账号密码
  final List<PendingInvite> pendingInvites; // 待处理的共享邀请

  User({
    required this.username,
    required this.salt,
    this.linkedUsers = const [],
    this.sharedGroupId,
    this.encryptedGroupCredentials,
    this.pendingInvites = const [],
  });

  bool get isInSharedGroup => sharedGroupId != null;

  Map<String, dynamic> toJson() => {
    'username': username,
    'salt': salt,
    'linkedUsers': linkedUsers,
    'sharedGroupId': sharedGroupId,
    'encryptedGroupCredentials': encryptedGroupCredentials,
    'pendingInvites': pendingInvites.map((i) => i.toJson()).toList(),
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    username: json['username'] ?? '',
    salt: json['salt'] ?? '',
    linkedUsers: json['linkedUsers'] != null 
        ? List<String>.from(json['linkedUsers'])
        : [],
    sharedGroupId: json['sharedGroupId'],
    encryptedGroupCredentials: json['encryptedGroupCredentials'],
    pendingInvites: json['pendingInvites'] != null
        ? (json['pendingInvites'] as List)
            .map((i) => PendingInvite.fromJson(i))
            .toList()
        : [],
  );

  User copyWith({
    String? username,
    String? salt,
    List<String>? linkedUsers,
    String? sharedGroupId,
    String? encryptedGroupCredentials,
    List<PendingInvite>? pendingInvites,
  }) {
    return User(
      username: username ?? this.username,
      salt: salt ?? this.salt,
      linkedUsers: linkedUsers ?? this.linkedUsers,
      sharedGroupId: sharedGroupId ?? this.sharedGroupId,
      encryptedGroupCredentials: encryptedGroupCredentials ?? this.encryptedGroupCredentials,
      pendingInvites: pendingInvites ?? this.pendingInvites,
    );
  }
}

// 待处理邀请
class PendingInvite {
  final String inviter; // 邀请人
  final DateTime timestamp; // 邀请时间
  final String? existingGroupId; // 如果是加入现有组，这里是组ID
  final String? virtualPassword; // 虚拟账号密码（仅用于加入现有组）

  PendingInvite({
    required this.inviter,
    required this.timestamp,
    this.existingGroupId,
    this.virtualPassword,
  });

  Map<String, dynamic> toJson() => {
    'inviter': inviter,
    'timestamp': timestamp.toIso8601String(),
    'existingGroupId': existingGroupId,
    'virtualPassword': virtualPassword,
  };

  factory PendingInvite.fromJson(Map<String, dynamic> json) => PendingInvite(
    inviter: json['inviter'] ?? '',
    timestamp: DateTime.parse(json['timestamp']),
    existingGroupId: json['existingGroupId'],
    virtualPassword: json['virtualPassword'],
  );
}
