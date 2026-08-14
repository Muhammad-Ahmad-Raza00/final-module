import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/project_model.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/empty_state.dart';
import 'project_form_screen.dart';
import 'project_submissions_screen.dart';

class ProjectsListScreen extends StatefulWidget {
  final CourseModel course;
  const ProjectsListScreen({super.key, required this.course});

  @override
  State<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends State<ProjectsListScreen> {
  late Future<List<ProjectModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<FirestoreService>().getProjectsForCourse(widget.course.id);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _delete(ProjectModel p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('"${p.title}" and all student submissions will be deleted.'),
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
      await context.read<FirestoreService>().deleteProject(p.id);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => ProjectFormScreen(courseId: widget.course.id)),
          );
          if (created == true) _refresh();
        },
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<ProjectModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final projects = snapshot.data ?? [];
            if (projects.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.folder_open_outlined,
                    title: 'No projects yet',
                    subtitle: 'Tap "New Project" to post one for this course.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: projects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _ProjectCard(
                project: projects[i],
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ProjectSubmissionsScreen(project: projects[i]),
                  ));
                  _refresh();
                },
                onEdit: () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => ProjectFormScreen(
                        courseId: widget.course.id,
                        project: projects[i],
                      ),
                    ),
                  );
                  if (updated == true) _refresh();
                },
                onDelete: () => _delete(projects[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPastDeadline = project.deadline.isBefore(DateTime.now());
    final dateFmt = DateFormat('MMM d, y • h:mm a');

    return Material(
      color: AppTheme.surfaceVariant,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (project.supportingFiles.isNotEmpty)
                      Text('${project.supportingFiles.length} supporting file(s)',
                          style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.event_outlined,
                            size: 14, color: isPastDeadline ? Colors.red : Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          dateFmt.format(project.deadline),
                          style: TextStyle(
                            fontSize: 12,
                            color: isPastDeadline ? Colors.red : Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20),
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(
                      value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
