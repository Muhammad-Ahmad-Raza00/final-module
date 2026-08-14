import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/auth_service.dart';
import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/models/user_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../dashboard/student_dashboard_shell.dart';

/// S1 — First-time onboarding, shown right after a student's first login.
/// Step 1: basic profile (name, photo optional, program/semester).
/// Step 2: interest selection (multi-select chips).
/// Saves to the `users` doc (interests: []) and sets onboardingComplete
/// so it only ever shows once.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _step = 0;

  // Step 1 state
  final _nameController = TextEditingController();
  final _programController = TextEditingController();
  final _semesterController = TextEditingController();
  // photo is optional and out of scope for a working upload pipeline in the
  // demo/no-Firebase-Storage stage — represented as a simple placeholder.
  bool _photoSelected = false;

  // Step 2 state — hardcoded interest list per S1 spec.
  static const List<String> _interestOptions = [
    'Web Dev',
    'AI/ML',
    'Networking',
    'Databases',
    'Mobile Dev',
  ];
  final Set<String> _selectedInterests = {};

  bool _saving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _programController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  bool get _step1Valid => _nameController.text.trim().isNotEmpty;

  void _goToStep2() {
    if (!_step1Valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name to continue.')),
      );
      return;
    }
    setState(() => _step = 1);
    _pageController.animateToPage(1,
        duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
  }

  void _goBackToStep1() {
    setState(() => _step = 0);
    _pageController.animateToPage(0,
        duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
  }

  Future<void> _finishOnboarding() async {
    if (_selectedInterests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one interest to continue.')),
      );
      return;
    }

    setState(() => _saving = true);

    final auth = context.read<AuthService>();
    final firestore = context.read<FirestoreService>();
    final existing = await firestore.getUser(auth.uid!);

    final user = (existing ?? AppUser(
      uid: auth.uid!,
      name: _nameController.text.trim(),
      email: 'student.demo@campusai.test',
      role: 'student',
      createdAt: DateTime.now(),
    ))
        .copyWith(
      name: _nameController.text.trim(),
      program: _programController.text.trim().isEmpty ? null : _programController.text.trim(),
      semester: _semesterController.text.trim().isEmpty ? null : _semesterController.text.trim(),
      interests: _selectedInterests.toList(),
      onboardingComplete: true,
    );

    await firestore.upsertUser(user);

    if (!mounted) return;
    setState(() => _saving = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const StudentDashboardShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            _StepDots(currentStep: _step),
            const SizedBox(height: 8),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _ProfileStep(
                    nameController: _nameController,
                    programController: _programController,
                    semesterController: _semesterController,
                    photoSelected: _photoSelected,
                    onTogglePhoto: () => setState(() => _photoSelected = !_photoSelected),
                    onNext: _goToStep2,
                  ),
                  _InterestsStep(
                    options: _interestOptions,
                    selected: _selectedInterests,
                    onToggle: (interest) => setState(() {
                      _selectedInterests.contains(interest)
                          ? _selectedInterests.remove(interest)
                          : _selectedInterests.add(interest);
                    }),
                    onBack: _goBackToStep1,
                    onFinish: _finishOnboarding,
                    saving: _saving,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  final int currentStep;
  const _StepDots({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (i) {
        final active = i == currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.secondary,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _ProfileStep extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController programController;
  final TextEditingController semesterController;
  final bool photoSelected;
  final VoidCallback onTogglePhoto;
  final VoidCallback onNext;

  const _ProfileStep({
    required this.nameController,
    required this.programController,
    required this.semesterController,
    required this.photoSelected,
    required this.onTogglePhoto,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Let\'s set up your profile', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Step 1 of 2 — tell us a bit about yourself',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: onTogglePhoto,
              child: CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.secondary,
                child: photoSelected
                    ? const Icon(Icons.person, color: AppColors.primary, size: 40)
                    : const Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 28),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              photoSelected ? 'Photo selected' : 'Add a photo (optional)',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: programController,
            decoration: const InputDecoration(
              labelText: 'Program (e.g. BS Computer Science)',
              prefixIcon: Icon(Icons.menu_book_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: semesterController,
            decoration: const InputDecoration(
              labelText: 'Semester (e.g. 5th)',
              prefixIcon: Icon(Icons.calendar_today_outlined),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(onPressed: onNext, child: const Text('Continue')),
        ],
      ),
    );
  }
}

class _InterestsStep extends StatelessWidget {
  final List<String> options;
  final Set<String> selected;
  final void Function(String) onToggle;
  final VoidCallback onBack;
  final VoidCallback onFinish;
  final bool saving;

  const _InterestsStep({
    required this.options,
    required this.selected,
    required this.onToggle,
    required this.onBack,
    required this.onFinish,
    required this.saving,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back)),
              const SizedBox(width: 4),
              Expanded(
                child: Text('What are you interested in?',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              'Step 2 of 2 — pick as many as you like, this powers your recommendations',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: options.map((interest) {
              final isSelected = selected.contains(interest);
              return ChoiceChip(
                label: Text(interest),
                selected: isSelected,
                onSelected: (_) => onToggle(interest),
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide.none,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: saving ? null : onFinish,
            child: saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Finish'),
          ),
        ],
      ),
    );
  }
}
