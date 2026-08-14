import 'package:flutter/material.dart';

/// Tiny ChangeNotifier so S10's Settings screen can flip the app between
/// AppTheme.light() and AppTheme.dark() at runtime.
class ThemeNotifier extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  void toggle(bool dark) {
    _mode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
