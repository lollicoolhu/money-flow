class User {
  final String username;
  final String salt;
  final List<String> linkedUsers; // 关联用户列表

  User({
    required this.username,
    required this.salt,
    this.linkedUsers = const [],
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'salt': salt,
    'linkedUsers': linkedUsers,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    username: json['username'] ?? '',
    salt: json['salt'] ?? '',
    linkedUsers: json['linkedUsers'] != null 
        ? List<String>.from(json['linkedUsers'])
        : [],
  );
}
