import 'package:flutter/material.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/widgets/status_badge.dart';
import '../assignments/assignments_list_screen.dart';
import '../projects/projects_list_screen.dart';
import '../videos/lecture_videos_screen.dart';
import '../resources/learning_resources_screen.dart';
import '../students/enrolled_students_screen.dart';

class CourseDetailShell extends StatelessWidget {
  final CourseModel course;
  const CourseDetailShell({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final isPublished = course.status == CourseStatus.published;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              pinned: true,
              floating: true,
              forceElevated: innerBoxIsScrolled,
              title: Text(course.name),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(96),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          Text(course.category,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: isPublished ? 'Published' : 'Draft',
                            color: isPublished ? Colors.green : Colors.orange,
                          ),
                        ],
                      ),
                    ),
                    const TabBar(
                      isScrollable: true,
                      tabs: [
                        Tab(text: 'Assignments'),
                        Tab(text: 'Projects'),
                        Tab(text: 'Lecture Videos'),
                        Tab(text: 'Resources'),
                        Tab(text: 'Students'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              AssignmentsListScreen(course: course),
              ProjectsListScreen(course: course),
              LectureVideosScreen(courseId: course.id),
              LearningResourcesScreen(courseId: course.id),
              EnrolledStudentsScreen(course: course),
            ],
          ),
        ),
      ),
    );
  }
}
