class AppUser {
  final String id;
  final String email;

  const AppUser({required this.id, required this.email});

  Map<String, dynamic> toMap() {
    return {'email': email};
  }

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(id: id, email: map['email'] as String);
  }
}
