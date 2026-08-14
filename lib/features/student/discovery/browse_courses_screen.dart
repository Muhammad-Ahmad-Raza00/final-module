import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/course_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import 'course_detail_screen.dart';

/// S3 — "Browse Courses" screen: all published courses with a search bar
/// that filters client-side by name/category.
class BrowseCoursesScreen extends StatefulWidget {
  const BrowseCoursesScreen({super.key});

  @override
  State<BrowseCoursesScreen> createState() => _BrowseCoursesScreenState();
}

class _BrowseCoursesScreenState extends State<BrowseCoursesScreen> {
  late Future<List<Course>> _future;
  final _searchController = TextEditingController();
  String _query = '';
  Set<String> _enrolledIds = {};

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Course>> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final courses = await firestore.getCourses(status: 'published');
    final enrollments = await firestore.getEnrollmentsForStudent(auth.uid!);
    _enrolledIds = enrollments.map((e) => e.courseId).toSet();
    return courses;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Browse Courses')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search by name or category',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Course>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CenteredLoader();

                final filtered = snapshot.data!.where((c) {
                  if (_query.isEmpty) return true;
                  return c.name.toLowerCase().contains(_query) ||
                      c.category.toLowerCase().contains(_query);
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No courses match your search.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final course = filtered[index];
                    final enrolled = _enrolledIds.contains(course.id);
                    return _CourseListTile(
                      course: course,
                      enrolled: enrolled,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: course.id)),
                        );
                        setState(() => _future = _load());
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseListTile extends StatelessWidget {
  final Course course;
  final bool enrolled;
  final VoidCallback onTap;

  const _CourseListTile({required this.course, required this.enrolled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.menu_book_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      course.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        StatusBadge(label: course.category, kind: StatusBadgeKind.info),
                        const SizedBox(width: 6),
                        StatusBadge(label: course.difficulty, kind: StatusBadgeKind.neutral),
                        if (enrolled) ...[
                          const SizedBox(width: 6),
                          const StatusBadge(label: 'Enrolled ✓', kind: StatusBadgeKind.success),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
