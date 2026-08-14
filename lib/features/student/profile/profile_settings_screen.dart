import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/auth_service.dart';
import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/models/user_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/theme/theme_notifier.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import '../../shared/auth/app_login_screen.dart';

/// S10 — Profile: name, photo, program/semester, editable interests
/// (re-uses S1's interest chip list). Settings: dark/light theme toggle,
/// logout (clears mock auth state, returns to login).
class ProfileSettingsScreen extends StatefulWidget {
  final bool embedded;
  const ProfileSettingsScreen({super.key, required this.embedded});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  static const List<String> _interestOptions = [
    'Web Dev',
    'AI/ML',
    'Networking',
    'Databases',
    'Mobile Dev',
  ];

  AppUser? _user;
  bool _loading = true;
  bool _saving = false;
  late Set<String> _selectedInterests;
  late TextEditingController _nameController;
  late TextEditingController _programController;
  late TextEditingController _semesterController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _programController = TextEditingController();
    _semesterController = TextEditingController();
    _selectedInterests = {};
    _load();
  }

  Future<void> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final user = await firestore.getUser(auth.uid!);
    if (!mounted) return;
    setState(() {
      _user = user;
      _selectedInterests = {...(user?.interests ?? [])};
      _nameController.text = user?.name ?? '';
      _programController.text = user?.program ?? '';
      _semesterController.text = user?.semester ?? '';
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _programController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = _user;
    if (user == null) return;
    setState(() => _saving = true);

    final firestore = context.read<FirestoreService>();
    final updated = user.copyWith(
      name: _nameController.text.trim(),
      program: _programController.text.trim().isEmpty ? null : _programController.text.trim(),
      semester: _semesterController.text.trim().isEmpty ? null : _semesterController.text.trim(),
      interests: _selectedInterests.toList(),
    );
    await firestore.upsertUser(updated);

    if (!mounted) return;
    setState(() {
      _user = updated;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
  }

  Future<void> _logout() async {
    final auth = context.read<AuthService>();
    await auth.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.embedded ? const CenteredLoader() : const Scaffold(body: CenteredLoader());
    }

    final themeNotifier = context.watch<ThemeNotifier>();

    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.secondary,
            child: const Icon(Icons.person, color: AppColors.primary, size: 40),
          ),
        ),
        const SizedBox(height: 24),
        Text('Profile', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _programController,
          decoration: const InputDecoration(labelText: 'Program', prefixIcon: Icon(Icons.menu_book_outlined)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _semesterController,
          decoration: const InputDecoration(labelText: 'Semester', prefixIcon: Icon(Icons.calendar_today_outlined)),
        ),
        const SizedBox(height: 24),
        Text('Interests', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _interestOptions.map((interest) {
            final isSelected = _selectedInterests.contains(interest);
            return ChoiceChip(
              label: Text(interest),
              selected: isSelected,
              onSelected: (_) => setState(() {
                isSelected ? _selectedInterests.remove(interest) : _selectedInterests.add(interest);
              }),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.secondary,
              labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save Changes'),
        ),
        const SizedBox(height: 32),
        Text('Settings', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Material(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          child: SwitchListTile(
            title: const Text('Dark theme'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: themeNotifier.isDark,
            activeColor: AppColors.primary,
            onChanged: (v) => themeNotifier.toggle(v),
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Log out', style: TextStyle(color: Colors.red)),
            onTap: _logout,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );

    if (widget.embedded) return content;
    return Scaffold(appBar: AppBar(title: const Text('Profile & Settings')), body: content);
  }
}
