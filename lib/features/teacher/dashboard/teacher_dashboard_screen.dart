import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/services/auth_service.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/status_badge.dart';
import '../courses/courses_list_screen.dart';
import '../courses/course_form_screen.dart';
import '../course_detail/course_detail_shell.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  late Future<List<CourseModel>> _coursesFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final teacherId = context.read<AuthService>().currentUser!.uid;
    _coursesFuture = context.read<FirestoreService>().getCoursesForTeacher(teacherId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _coursesFuture;
  }

  void _goTo(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)).then((_) => _refresh());
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser!;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: FutureBuilder<List<CourseModel>>(
            future: _coursesFuture,
            builder: (context, snapshot) {
              final courses = snapshot.data ?? [];
              final loading = snapshot.connectionState == ConnectionState.waiting;
              final totalEnrolled = courses.fold<int>(0, (sum, c) => sum + c.enrolledCount);
              final activeCourses =
                  courses.where((c) => c.status == CourseStatus.published).length;
              final preview = courses.take(3).toList();

              return ListView(
                padding: EdgeInsets.zero,
                children: [
                  _Header(
                    name: user.name,
                    title: user.title,
                    onAvatarTap: () => _goTo(const ProfileScreen()),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -28),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _StatsCard(
                        enrolled: totalEnrolled,
                        activeCourses: activeCourses,
                        loading: loading,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('My Courses', style: Theme.of(context).textTheme.titleMedium),
                        GestureDetector(
                          onTap: () => _goTo(const CoursesListScreen()),
                          child: Text(
                            'View all',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: loading
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : preview.isEmpty
                            ? _EmptyCoursesRow(
                                onCreate: () => _goTo(const CourseFormScreen()),
                              )
                            : Column(
                                children: preview
                                    .map((c) => Padding(
                                          padding: const EdgeInsets.only(bottom: 8),
                                          child: _CoursePreviewTile(
                                            course: c,
                                            onTap: () => _goTo(CourseDetailShell(course: c)),
                                          ),
                                        ))
                                    .toList(),
                              ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _goTo(const CourseFormScreen()),
                            child: const Text('+ New Course'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.surfaceVariant,
                              foregroundColor: Theme.of(context).colorScheme.primary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _goTo(const CoursesListScreen()),
                            child: const Text('My Courses'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: _DashboardNavBar(
        onCourses: () => _goTo(const CoursesListScreen()),
        onProfile: () => _goTo(const ProfileScreen()),
        onSettings: () => _goTo(const SettingsScreen()),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final String? title;
  final VoidCallback onAvatarTap;

  const _Header({required this.name, required this.title, required this.onAvatarTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 44),
      decoration: const BoxDecoration(color: AppTheme.primary),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WELCOME BACK',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.secondary.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (title != null && title!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      title!,
                      style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.75)),
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onAvatarTap,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final int enrolled;
  final int activeCourses;
  final bool loading;

  const _StatsCard({required this.enrolled, required this.activeCourses, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(label: 'Enrolled students', value: loading ? '—' : '$enrolled'),
          ),
          Container(width: 1, height: 34, color: const Color(0xFFEDEAF7)),
          Expanded(
            child: _StatItem(label: 'Active courses', value: loading ? '—' : '$activeCourses'),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
              fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF26215C)),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black45)),
      ],
    );
  }
}

class _CoursePreviewTile extends StatelessWidget {
  final CourseModel course;
  final VoidCallback onTap;
  const _CoursePreviewTile({required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isPublished = course.status == CourseStatus.published;
    return Material(
      color: AppTheme.surfaceVariant,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.secondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.menu_book_rounded,
                    size: 18, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${course.category} · ${course.enrolledCount} students',
                        style: const TextStyle(fontSize: 11, color: Colors.black45)),
                  ],
                ),
              ),
              StatusBadge(
                label: isPublished ? 'Published' : 'Draft',
                color: isPublished ? Colors.green : Colors.orange,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCoursesRow extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyCoursesRow({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book_outlined, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('No courses yet — create your first one.',
                style: TextStyle(fontSize: 13, color: Colors.black54)),
          ),
          TextButton(onPressed: onCreate, child: const Text('Create')),
        ],
      ),
    );
  }
}

class _DashboardNavBar extends StatelessWidget {
  final VoidCallback onCourses;
  final VoidCallback onProfile;
  final VoidCallback onSettings;

  const _DashboardNavBar({
    required this.onCourses,
    required this.onProfile,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0EDF9))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(icon: Icons.home_rounded, label: 'Dashboard', selected: true, onTap: () {}),
            _NavItem(icon: Icons.menu_book_rounded, label: 'Courses', onTap: onCourses),
            _NavItem(icon: Icons.person_rounded, label: 'Profile', onTap: onProfile),
            _NavItem(icon: Icons.tune_rounded, label: 'Settings', onTap: onSettings),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primary : Colors.black38;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}
