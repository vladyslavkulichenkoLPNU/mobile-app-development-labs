class User {
  final String name;
  final String email;
  final String password;

  const User({required this.name, required this.email, required this.password});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User &&
        other.name == name &&
        other.email == email &&
        other.password == password;
  }

  @override
  int get hashCode => Object.hash(name, email, password);
}
