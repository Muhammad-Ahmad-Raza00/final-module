enum UserRole { teacher, student }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String? photoUrl;
  final List<String> interests;
  final DateTime createdAt;
  // Not part of the Shared Foundation `users` schema — Teacher-track-only
  // convenience field for the T10 profile screen (department/title).
  final String? title;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
    this.interests = const [],
    required this.createdAt,
    this.title,
  });

  UserModel copyWith({
    String? name,
    String? email,
    String? photoUrl,
    List<String>? interests,
    String? title,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      interests: interests ?? this.interests,
      createdAt: createdAt,
      title: title ?? this.title,
    );
  }
}
