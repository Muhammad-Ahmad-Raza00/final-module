import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/teacher/services/auth_service.dart' as teacher_core;
import '../../../core/teacher/models/user_model.dart' as teacher_core;
import '../../../core/student/services/auth_service.dart' as student_core;
import '../../../core/student/services/firestore_service.dart' as student_core;

import '../../teacher/dashboard/teacher_dashboard_screen.dart';
import '../../student/onboarding/onboarding_screen.dart';
import '../../student/dashboard/student_dashboard_shell.dart';

/// Single entry point for the merged app. Both the Teacher and Student
/// tracks were built with the exact same two demo accounts (per the
/// Shared Foundation), so this screen just checks which email was typed
/// and delegates to that track's own AuthService — each track's screens,
/// state, and fake backend are otherwise untouched.
class AppLoginScreen extends StatefulWidget {
  const AppLoginScreen({super.key});

  static const teacherEmail = 'teacher.demo@campusai.test';
  static const studentEmail = 'student.demo@campusai.test';

  @override
  State<AppLoginScreen> createState() => _AppLoginScreenState();
}

class _AppLoginScreenState extends State<AppLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: AppLoginScreen.teacherEmail);
  final _passwordController = TextEditingController(text: 'demo1234');
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    try {
      if (email == AppLoginScreen.teacherEmail) {
        await _loginAsTeacher(email, password);
      } else if (email == AppLoginScreen.studentEmail) {
        await _loginAsStudent(email, password);
      } else {
        setState(() => _error = 'Invalid email or password.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginAsTeacher(String email, String password) async {
    final role = await context.read<teacher_core.AuthService>().login(email, password);
    if (!mounted) return;
    if (role == teacher_core.UserRole.teacher) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TeacherDashboardScreen()),
      );
    } else {
      setState(() => _error = 'Invalid email or password.');
    }
  }

  Future<void> _loginAsStudent(String email, String password) async {
    final auth = context.read<student_core.AuthService>();
    final role = await auth.login(email, password);
    if (!mounted) return;
    if (role != 'student') {
      setState(() => _error = 'Invalid email or password.');
      return;
    }

    final user = await context.read<student_core.FirestoreService>().getUser(auth.uid!);
    if (!mounted) return;
    final needsOnboarding = user == null || !user.onboardingComplete;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            needsOnboarding ? const OnboardingScreen() : const StudentDashboardShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('CampusAI', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    const Text('Sign in to continue',
                        style: TextStyle(color: Colors.black54)),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.length < 4) ? 'Enter your password' : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Log In'),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _emailController.text = AppLoginScreen.teacherEmail;
                              _passwordController.text = 'demo1234';
                            },
                            child: const Text('Teacher demo', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _emailController.text = AppLoginScreen.studentEmail;
                              _passwordController.text = 'demo1234';
                            },
                            child: const Text('Student demo', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
