class User {
  final String username;
  final String salt;

  User({
    required this.username,
    required this.salt,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'salt': salt,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    username: json['username'] ?? '',
    salt: json['salt'] ?? '',
  );
}
