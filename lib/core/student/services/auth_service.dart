import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Demo Auth (per Shared Foundation — real Firebase Auth/JWT is DEFERRED).
///
/// Two hardcoded demo accounts:
///   teacher.demo@campusai.test / demo1234 -> role 'teacher'
///   student.demo@campusai.test / demo1234 -> role 'student'
///
/// `login()` just checks against these two hardcoded pairs and returns a
/// role. State is held here (a ChangeNotifier consumed via Provider) and
/// mirrored into SharedPreferences so a logged-in session survives an app
/// restart. There is no real token/session security here — swap in real
/// Firebase Auth later without touching calling code, since callers only
/// depend on `currentUser`, `role`, `login()`, `logout()`.
class DemoAccount {
  final String email;
  final String password;
  final String role;
  final String uid;
  final String name;

  const DemoAccount({
    required this.email,
    required this.password,
    required this.role,
    required this.uid,
    required this.name,
  });
}

class AuthService extends ChangeNotifier {
  static const _prefsUidKey = 'campusai_logged_in_uid';
  static const _prefsRoleKey = 'campusai_logged_in_role';

  static const List<DemoAccount> demoAccounts = [
    DemoAccount(
      email: 'teacher.demo@campusai.test',
      password: 'demo1234',
      role: 'teacher',
      uid: 'demo-teacher-uid',
      name: 'Demo Teacher',
    ),
    DemoAccount(
      email: 'student.demo@campusai.test',
      password: 'demo1234',
      role: 'student',
      uid: 'demo-student-uid',
      name: 'Demo Student',
    ),
  ];

  String? _uid;
  String? _role;
  bool _initialized = false;

  String? get uid => _uid;
  String? get role => _role;
  bool get isLoggedIn => _uid != null;
  bool get initialized => _initialized;

  /// Call once at app startup to restore a persisted session.
  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    _uid = prefs.getString(_prefsUidKey);
    _role = prefs.getString(_prefsRoleKey);
    _initialized = true;
    notifyListeners();
  }

  /// Returns the matched role on success, or null if the credentials don't
  /// match either hardcoded demo account.
  Future<String?> login(String email, String password) async {
    // Simulate a small network delay so the login screen's loading state
    // is exercised the same way a real auth call would.
    await Future.delayed(const Duration(milliseconds: 400));

    final match = demoAccounts.where(
      (a) => a.email.toLowerCase() == email.trim().toLowerCase() && a.password == password,
    );

    if (match.isEmpty) return null;

    final account = match.first;
    _uid = account.uid;
    _role = account.role;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsUidKey, account.uid);
    await prefs.setString(_prefsRoleKey, account.role);

    notifyListeners();
    return account.role;
  }

  Future<void> logout() async {
    _uid = null;
    _role = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsUidKey);
    await prefs.remove(_prefsRoleKey);
    notifyListeners();
  }
}
