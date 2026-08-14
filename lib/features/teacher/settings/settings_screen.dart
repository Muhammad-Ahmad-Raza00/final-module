import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/services/auth_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/theme/theme_controller.dart';
import '../../shared/auth/app_login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to access your courses.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthService>().logout();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AppLoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SwitchListTile(
              value: themeController.isDark,
              onChanged: (v) => context.read<ThemeController>().toggle(v),
              secondary: Icon(themeController.isDark
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded),
              title: const Text('Dark theme'),
              subtitle: const Text('Matches the CampusAI shared theme setup',
                  style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(height: 24),
          Material(
            color: AppTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _confirmLogout(context),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Log Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
