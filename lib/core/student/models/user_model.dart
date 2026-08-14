/// Firestore collection: `users`
/// Fields: { uid, name, email, role, photoUrl, interests: [], createdAt }
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role; // 'teacher' | 'student'
  final String? photoUrl;
  final List<String> interests;
  final DateTime createdAt;

  // Not part of the Firestore spec's field list, but needed by S1's
  // onboarding flow ("Store an onboardingComplete flag so it only shows
  // once") and S1's "program/semester" profile step. Kept on the same
  // doc since onboarding writes to the `users` doc.
  final String? program;
  final String? semester;
  final bool onboardingComplete;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
    this.interests = const [],
    required this.createdAt,
    this.program,
    this.semester,
    this.onboardingComplete = false,
  });

  AppUser copyWith({
    String? name,
    String? email,
    String? role,
    String? photoUrl,
    List<String>? interests,
    DateTime? createdAt,
    String? program,
    String? semester,
    bool? onboardingComplete,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      interests: interests ?? this.interests,
      createdAt: createdAt ?? this.createdAt,
      program: program ?? this.program,
      semester: semester ?? this.semester,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'role': role,
        'photoUrl': photoUrl,
        'interests': interests,
        'createdAt': createdAt.toIso8601String(),
        'program': program,
        'semester': semester,
        'onboardingComplete': onboardingComplete,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        uid: map['uid'] as String,
        name: map['name'] as String? ?? '',
        email: map['email'] as String,
        role: map['role'] as String,
        photoUrl: map['photoUrl'] as String?,
        interests: List<String>.from(map['interests'] as List? ?? const []),
        createdAt: DateTime.tryParse(map['createdAt']?.toString() ?? '') ?? DateTime.now(),
        program: map['program'] as String?,
        semester: map['semester'] as String?,
        onboardingComplete: map['onboardingComplete'] as bool? ?? false,
      );
}
