class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final double balance; // <- Add this

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.balance,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: json['role'],
      balance: (json['balance'] ?? 0).toDouble(), // <- make sure it's double
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'balance': balance,
    };
  }
}
