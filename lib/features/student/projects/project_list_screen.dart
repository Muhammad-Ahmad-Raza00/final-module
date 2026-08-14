import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/project_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import 'project_detail_screen.dart';

/// S6 — List projects for a course: title, deadline, submission status.
class ProjectListScreen extends StatefulWidget {
  final String courseId;
  final bool embedded;

  const ProjectListScreen({super.key, required this.courseId, this.embedded = false});

  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  late Future<_ProjectsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ProjectsData> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final projects = await firestore.getProjects(widget.courseId);

    final statuses = <String, ProjectSubmission?>{};
    for (final p in projects) {
      statuses[p.id] = await firestore.getProjectSubmission(p.id, auth.uid!);
    }
    return _ProjectsData(projects: projects, submissions: statuses);
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<_ProjectsData>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final data = snapshot.data!;
        if (data.projects.isEmpty) {
          return const EmptyState(
            icon: Icons.folder_outlined,
            message: 'No projects have been posted for this course yet.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: data.projects.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final p = data.projects[index];
              final submission = data.submissions[p.id];
              return _ProjectTile(
                project: p,
                submission: submission,
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: p.id)),
                  );
                  _refresh();
                },
              );
            },
          ),
        );
      },
    );

    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('Projects')), body: body);
  }
}

class _ProjectsData {
  final List<Project> projects;
  final Map<String, ProjectSubmission?> submissions;
  _ProjectsData({required this.projects, required this.submissions});
}

class _ProjectTile extends StatelessWidget {
  final Project project;
  final ProjectSubmission? submission;
  final VoidCallback onTap;

  const _ProjectTile({required this.project, required this.submission, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (label, kind) = _statusInfo(submission);
    final overdue = DateTime.now().isAfter(project.deadline) && submission == null;

    return Material(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(project.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.event_outlined, size: 14, color: Colors.black45),
                  const SizedBox(width: 4),
                  Text(
                    'Due ${_formatDate(project.deadline)}',
                    style: TextStyle(fontSize: 12, color: overdue ? Colors.red : Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              StatusBadge(label: label, kind: kind),
            ],
          ),
        ),
      ),
    );
  }

  (String, StatusBadgeKind) _statusInfo(ProjectSubmission? s) {
    if (s == null) return ('Not submitted', StatusBadgeKind.warning);
    if (s.grade != null) return ('Graded • ${s.grade}', StatusBadgeKind.success);
    return ('Submitted', StatusBadgeKind.info);
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
