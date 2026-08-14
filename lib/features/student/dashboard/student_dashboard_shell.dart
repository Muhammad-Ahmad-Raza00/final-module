import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/auth_service.dart';
import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/models/course_model.dart';
import '../../../core/student/models/enrollment_model.dart';
import '../../../core/student/models/user_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import '../discovery/browse_courses_screen.dart';
import '../discovery/course_detail_screen.dart';
import '../course/course_home_screen.dart';
import '../ai_chat/ai_chat_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_settings_screen.dart';

/// S2 — Root shell for the logged-in student experience. Bottom nav choice
/// (rather than a drawer) since it puts Home / AI Teacher / Notifications /
/// Profile one tap away, matching the dashboard's "entry point" sections.
class StudentDashboardShell extends StatefulWidget {
  const StudentDashboardShell({super.key});

  @override
  State<StudentDashboardShell> createState() => _StudentDashboardShellState();
}

class _StudentDashboardShellState extends State<StudentDashboardShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = const [
      _HomeDashboardTab(),
      AiChatScreen(embedded: true),
      NotificationsScreen(embedded: true),
      ProfileSettingsScreen(embedded: true),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: tabs)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: AppColors.secondary,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.smart_toy_outlined), selectedIcon: Icon(Icons.smart_toy), label: 'AI Teacher'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), selectedIcon: Icon(Icons.notifications), label: 'Alerts'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

/// The Home tab — this is the actual "dashboard" from the S2 spec:
/// Recommended Courses / My Enrolled Courses as preview rows, plus entry
/// points into AI Teacher, Notifications, and Profile/Settings.
class _HomeDashboardTab extends StatefulWidget {
  const _HomeDashboardTab();

  @override
  State<_HomeDashboardTab> createState() => _HomeDashboardTabState();
}

class _HomeDashboardTabState extends State<_HomeDashboardTab> {
  late Future<_DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final uid = auth.uid!;

    final user = await firestore.getUser(uid);
    final allCourses = await firestore.getCourses(status: 'published');
    final enrollments = await firestore.getEnrollmentsForStudent(uid);
    final enrolledIds = enrollments.map((e) => e.courseId).toSet();

    final interests = user?.interests ?? const [];
    final recommended = allCourses
        .where((c) => interests.contains(c.category) && !enrolledIds.contains(c.id))
        .toList();

    final enrolledCourses =
        allCourses.where((c) => enrolledIds.contains(c.id)).toList();

    return _DashboardData(
      user: user,
      recommended: recommended,
      enrolled: enrolledCourses,
    );
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DashboardData>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final data = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  'Hi, ${data.user?.name ?? 'there'} 👋',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),

              SectionHeader(
                title: 'Recommended Courses',
                onSeeAll: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BrowseCoursesScreen()),
                ),
              ),
              HorizontalPreviewRow(
                emptyState: const EmptyState(
                  icon: Icons.explore_outlined,
                  message: 'No recommendations yet — set your interests in Profile.',
                ),
                children: data.recommended
                    .map((c) => _CourseCard(
                          course: c,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => CourseDetailScreen(courseId: c.id)),
                          ),
                        ))
                    .toList(),
              ),

              SectionHeader(
                title: 'My Enrolled Courses',
                onSeeAll: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BrowseCoursesScreen()),
                ),
              ),
              HorizontalPreviewRow(
                emptyState: const EmptyState(
                  icon: Icons.menu_book_outlined,
                  message: 'You haven\'t enrolled in any courses yet.',
                ),
                children: data.enrolled
                    .map((c) => _CourseCard(
                          course: c,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => CourseHomeScreen(courseId: c.id)),
                          ),
                        ))
                    .toList(),
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardData {
  final AppUser? user;
  final List<Course> recommended;
  final List<Course> enrolled;

  _DashboardData({required this.user, required this.recommended, required this.enrolled});
}

class _CourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onTap;

  const _CourseCard({required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(course.category, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 10),
            Text(
              course.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            Row(
              children: [
                const Icon(Icons.bar_chart, size: 14, color: Colors.black45),
                const SizedBox(width: 4),
                Text(course.difficulty, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const Spacer(),
                const Icon(Icons.people_outline, size: 14, color: Colors.black45),
                const SizedBox(width: 2),
                Text('${course.enrolledCount}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
