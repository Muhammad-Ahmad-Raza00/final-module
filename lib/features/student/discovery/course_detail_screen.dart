import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/course_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import '../course/course_home_screen.dart';

/// S3 — Course detail screen: name, description, category, difficulty,
/// prerequisites, enrolled count, thumbnail, and an Enroll button that
/// immediately reflects enrollment ("Enrolled ✓" / "Continue").
class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Course? _course;
  bool _enrolled = false;
  bool _loading = true;
  bool _enrolling = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final course = await firestore.getCourse(widget.courseId);
    final enrolled = await firestore.isEnrolled(widget.courseId, auth.uid!);
    if (!mounted) return;
    setState(() {
      _course = course;
      _enrolled = enrolled;
      _loading = false;
    });
  }

  Future<void> _enroll() async {
    setState(() => _enrolling = true);
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    await firestore.enrollStudent(widget.courseId, auth.uid!);
    final refreshed = await firestore.getCourse(widget.courseId);
    if (!mounted) return;
    setState(() {
      _enrolled = true;
      _enrolling = false;
      _course = refreshed;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Enrolled in ${_course?.name ?? 'course'}!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: CenteredLoader());
    }
    final course = _course;
    if (course == null) {
      return const Scaffold(body: EmptyState(icon: Icons.error_outline, message: 'Course not found.'));
    }

    return Scaffold(
      appBar: AppBar(title: Text(course.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(20)),
              alignment: Alignment.center,
              child: const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 56),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                StatusBadge(label: course.category, kind: StatusBadgeKind.info),
                const SizedBox(width: 8),
                StatusBadge(label: course.difficulty, kind: StatusBadgeKind.neutral),
              ],
            ),
            const SizedBox(height: 12),
            Text(course.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.people_outline, size: 16, color: Colors.black45),
                const SizedBox(width: 4),
                Text('${course.enrolledCount} students enrolled', style: const TextStyle(color: Colors.black54)),
              ],
            ),
            const SizedBox(height: 20),
            Text('Description', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(course.description, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
            Text('Prerequisites', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (course.prerequisites.isEmpty)
              const Text('None', style: TextStyle(color: Colors.black54))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: course.prerequisites
                    .map((p) => StatusBadge(label: p, kind: StatusBadgeKind.neutral))
                    .toList(),
              ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _enrolling
                  ? null
                  : _enrolled
                      ? () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => CourseHomeScreen(courseId: course.id)),
                          )
                      : _enroll,
              style: _enrolled
                  ? ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15803D))
                  : null,
              child: _enrolling
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_enrolled ? 'Enrolled ✓  •  Continue' : 'Enroll'),
            ),
          ],
        ),
      ),
    );
  }
}
