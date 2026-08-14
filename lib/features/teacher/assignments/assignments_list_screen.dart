import 'package:flutter/material.dart';
import '../../../core/teacher/theme/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/assignment_model.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/widgets/empty_state.dart';
import 'assignment_form_screen.dart';
import 'assignment_submissions_screen.dart';

class AssignmentsListScreen extends StatefulWidget {
  final CourseModel course;
  const AssignmentsListScreen({super.key, required this.course});

  @override
  State<AssignmentsListScreen> createState() => _AssignmentsListScreenState();
}

class _AssignmentsListScreenState extends State<AssignmentsListScreen> {
  late Future<List<AssignmentModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<FirestoreService>().getAssignmentsForCourse(widget.course.id);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _delete(AssignmentModel a) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete assignment?'),
        content: Text('"${a.title}" and all student submissions will be deleted.'),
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
      await context.read<FirestoreService>().deleteAssignment(a.id);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New Assignment'),
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => AssignmentFormScreen(courseId: widget.course.id)),
          );
          if (created == true) _refresh();
        },
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<AssignmentModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final assignments = snapshot.data ?? [];
            if (assignments.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No assignments yet',
                    subtitle: 'Tap "New Assignment" to post one for this course.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: assignments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _AssignmentCard(
                assignment: assignments[i],
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => AssignmentSubmissionsScreen(assignment: assignments[i]),
                  ));
                  _refresh();
                },
                onEdit: () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => AssignmentFormScreen(
                        courseId: widget.course.id,
                        assignment: assignments[i],
                      ),
                    ),
                  );
                  if (updated == true) _refresh();
                },
                onDelete: () => _delete(assignments[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final AssignmentModel assignment;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AssignmentCard({
    required this.assignment,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPastDeadline = assignment.deadline.isBefore(DateTime.now());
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
                    Text(assignment.title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      assignment.instructions,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.event_outlined,
                            size: 14, color: isPastDeadline ? Colors.red : Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          dateFmt.format(assignment.deadline),
                          style: TextStyle(
                            fontSize: 12,
                            color: isPastDeadline ? Colors.red : Colors.black45,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.star_outline, size: 14, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text('${assignment.totalMarks.toStringAsFixed(0)} marks',
                            style: const TextStyle(fontSize: 12, color: Colors.black45)),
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
