import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/models/course_model.dart';
import '../../../core/student/models/course_content_models.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import '../assignments/assignment_list_screen.dart';
import '../projects/project_list_screen.dart';
import '../resources/lecture_videos_tab.dart';
import '../resources/learning_resources_tab.dart';

/// S4 — Router into an enrolled course. Tabbed view with Learning
/// Resources / Lecture Videos / Assignments / Projects / Announcements.
/// The tab shell + Announcements tab are fully built here; the other four
/// tabs are separate chunks (S5, S6, S7) wired in as their own widgets.
class CourseHomeScreen extends StatefulWidget {
  final String courseId;
  const CourseHomeScreen({super.key, required this.courseId});

  @override
  State<CourseHomeScreen> createState() => _CourseHomeScreenState();
}

class _CourseHomeScreenState extends State<CourseHomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Course? _course;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadCourse();
  }

  Future<void> _loadCourse() async {
    final firestore = context.read<FirestoreService>();
    final course = await firestore.getCourse(widget.courseId);
    if (!mounted) return;
    setState(() => _course = course);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_course?.name ?? 'Course'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Resources'),
            Tab(text: 'Videos'),
            Tab(text: 'Assignments'),
            Tab(text: 'Projects'),
            Tab(text: 'Announcements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          LearningResourcesTab(courseId: widget.courseId),
          LectureVideosTab(courseId: widget.courseId),
          AssignmentListScreen(courseId: widget.courseId, embedded: true),
          ProjectListScreen(courseId: widget.courseId, embedded: true),
          _AnnouncementsTab(courseId: widget.courseId),
        ],
      ),
    );
  }
}

/// Announcements tab — read-only list of `announcements` docs for this
/// course, newest first. Fully built as part of S4.
class _AnnouncementsTab extends StatefulWidget {
  final String courseId;
  const _AnnouncementsTab({required this.courseId});

  @override
  State<_AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<_AnnouncementsTab> {
  late Future<List<Announcement>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<FirestoreService>().getAnnouncements(widget.courseId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Announcement>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final announcements = snapshot.data!;
        if (announcements.isEmpty) {
          return const EmptyState(
            icon: Icons.campaign_outlined,
            message: 'No announcements yet for this course.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: announcements.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final a = announcements[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.campaign_outlined, color: Colors.black54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.message),
                        const SizedBox(height: 6),
                        Text(
                          _formatDate(a.createdAt),
                          style: const TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
