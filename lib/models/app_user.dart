enum UserRole {
  student,
  secretariat;

  String get label => this == UserRole.student ? 'Student' : 'Secretariat';

  static UserRole fromString(String? value) =>
      value == 'secretariat' ? UserRole.secretariat : UserRole.student;
}

/// The logged-in user. Built from the Firestore document users/{uid}.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.matricNo = '',
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String matricNo;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      role: UserRole.fromString(data['role'] as String?),
      matricNo: (data['matricNo'] as String?) ?? '',
    );
  }
}
