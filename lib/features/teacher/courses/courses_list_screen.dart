import 'package:flutter/material.dart';
import '../../../core/teacher/theme/app_theme.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/services/auth_service.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/widgets/empty_state.dart';
import '../../../core/teacher/widgets/status_badge.dart';
import '../course_detail/course_detail_shell.dart';
import 'course_form_screen.dart';

class CoursesListScreen extends StatefulWidget {
  const CoursesListScreen({super.key});

  @override
  State<CoursesListScreen> createState() => _CoursesListScreenState();
}

class _CoursesListScreenState extends State<CoursesListScreen> {
  late Future<List<CourseModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final teacherId = context.read<AuthService>().currentUser!.uid;
    _future = context.read<FirestoreService>().getCoursesForTeacher(teacherId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _togglePublish(CourseModel course) async {
    final newStatus =
        course.status == CourseStatus.published ? CourseStatus.draft : CourseStatus.published;
    await context.read<FirestoreService>().updateCourse(course.copyWith(status: newStatus));
    _refresh();
  }

  Future<void> _delete(CourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text('"${course.name}" and all of its content will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await context.read<FirestoreService>().deleteCourse(course.id);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Courses')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New Course'),
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const CourseFormScreen()),
          );
          if (created == true) _refresh();
        },
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<CourseModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final courses = snapshot.data ?? [];
            if (courses.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 80),
                  EmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'No courses yet',
                    subtitle: 'Tap "New Course" to create your first course.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: courses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _CourseCard(
                course: courses[i],
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => CourseDetailShell(course: courses[i]),
                  ));
                  _refresh();
                },
                onEdit: () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => CourseFormScreen(course: courses[i])),
                  );
                  if (updated == true) _refresh();
                },
                onTogglePublish: () => _togglePublish(courses[i]),
                onDelete: () => _delete(courses[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onTogglePublish;
  final VoidCallback onDelete;

  const _CourseCard({
    required this.course,
    required this.onTap,
    required this.onEdit,
    required this.onTogglePublish,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPublished = course.status == CourseStatus.published;
    return Material(
      color: AppTheme.surfaceVariant,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(course.name, style: Theme.of(context).textTheme.titleMedium),
                  ),
                  StatusBadge(
                    label: isPublished ? 'Published' : 'Draft',
                    color: isPublished ? Colors.green : Colors.orange,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (v) {
                      if (v == 'edit') onEdit();
                      if (v == 'publish') onTogglePublish();
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'publish',
                        child: Text(isPublished ? 'Unpublish' : 'Publish'),
                      ),
                      const PopupMenuItem(
                          value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(course.category,
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12)),
              const SizedBox(height: 8),
              Text(
                course.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.people_outline, size: 16, color: Colors.black45),
                  const SizedBox(width: 4),
                  Text('${course.enrolledCount} enrolled',
                      style: const TextStyle(color: Colors.black45, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
