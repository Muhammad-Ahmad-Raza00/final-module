import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

/// Mock in-memory auth. Real Firebase Auth / JWT / university email is
/// DEFERRED per the CampusAI shared foundation spec — do not build it yet.
class AuthService extends ChangeNotifier {
  static const _demoAccounts = {
    'teacher.demo@campusai.test': _DemoAccount(
      password: 'demo1234',
      role: UserRole.teacher,
      uid: 'teacher-demo-uid',
      name: 'Dr. Ahmad Raza',
    ),
    'student.demo@campusai.test': _DemoAccount(
      password: 'demo1234',
      role: UserRole.student,
      uid: 'student-demo-uid',
      name: 'Ali Hassan',
    ),
  };

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// Returns the logged-in user's role, or null if credentials are invalid.
  Future<UserRole?> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 400)); // feels real
    final account = _demoAccounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      return null;
    }
    _currentUser = UserModel(
      uid: account.uid,
      name: account.name,
      email: email.trim().toLowerCase(),
      role: account.role,
      createdAt: DateTime.now(),
    );
    notifyListeners();
    return account.role;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  /// T10 — Profile: name, photo, department/title.
  void updateProfile({String? name, String? photoUrl, String? title}) {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      name: name,
      photoUrl: photoUrl,
      title: title,
    );
    notifyListeners();
  }
}

class _DemoAccount {
  final String password;
  final UserRole role;
  final String uid;
  final String name;

  const _DemoAccount({
    required this.password,
    required this.role,
    required this.uid,
    required this.name,
  });
}
