class XAccount {
  const XAccount({
    required this.id,
    required this.username,
    required this.name,
    this.needsSignIn = false,
  });

  final String id;
  final String username;
  final String name;
  final bool needsSignIn;

  XAccount copyWith({bool? needsSignIn}) {
    return XAccount(
      id: id,
      username: username,
      name: name,
      needsSignIn: needsSignIn ?? this.needsSignIn,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'username': username,
    'name': name,
    'needsSignIn': needsSignIn,
  };

  factory XAccount.fromJson(Map<String, Object?> json) {
    return XAccount(
      id: json['id']! as String,
      username: json['username']! as String,
      name: json['name']! as String,
      needsSignIn: json['needsSignIn'] as bool? ?? false,
    );
  }
}
