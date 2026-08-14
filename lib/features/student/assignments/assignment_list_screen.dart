import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/assignment_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import 'assignment_detail_screen.dart';

/// S5 — List assignments for a course: title, deadline, total marks, and a
/// submission status badge (Not submitted / Submitted / Graded).
class AssignmentListScreen extends StatefulWidget {
  final String courseId;
  /// When true, this is rendered inside CourseHomeScreen's TabBarView (S4)
  /// and should not show its own Scaffold/AppBar.
  final bool embedded;

  const AssignmentListScreen({super.key, required this.courseId, this.embedded = false});

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  late Future<_AssignmentsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_AssignmentsData> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final assignments = await firestore.getAssignments(widget.courseId);

    final statuses = <String, AssignmentSubmission?>{};
    for (final a in assignments) {
      statuses[a.id] = await firestore.getAssignmentSubmission(a.id, auth.uid!);
    }
    return _AssignmentsData(assignments: assignments, submissions: statuses);
  }

  void _refresh() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<_AssignmentsData>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final data = snapshot.data!;
        if (data.assignments.isEmpty) {
          return const EmptyState(
            icon: Icons.assignment_outlined,
            message: 'No assignments have been posted for this course yet.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: data.assignments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final a = data.assignments[index];
              final submission = data.submissions[a.id];
              return _AssignmentTile(
                assignment: a,
                submission: submission,
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => AssignmentDetailScreen(assignmentId: a.id)),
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
    return Scaffold(appBar: AppBar(title: const Text('Assignments')), body: body);
  }
}

class _AssignmentsData {
  final List<Assignment> assignments;
  final Map<String, AssignmentSubmission?> submissions;
  _AssignmentsData({required this.assignments, required this.submissions});
}

class _AssignmentTile extends StatelessWidget {
  final Assignment assignment;
  final AssignmentSubmission? submission;
  final VoidCallback onTap;

  const _AssignmentTile({required this.assignment, required this.submission, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (label, kind) = _statusInfo(submission);
    final overdue = DateTime.now().isAfter(assignment.deadline) && submission == null;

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
              Text(assignment.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.event_outlined, size: 14, color: Colors.black45),
                  const SizedBox(width: 4),
                  Text(
                    'Due ${_formatDate(assignment.deadline)}',
                    style: TextStyle(fontSize: 12, color: overdue ? Colors.red : Colors.black54),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.grade_outlined, size: 14, color: Colors.black45),
                  const SizedBox(width: 4),
                  Text('${assignment.totalMarks} marks', style: const TextStyle(fontSize: 12, color: Colors.black54)),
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

  (String, StatusBadgeKind) _statusInfo(AssignmentSubmission? s) {
    if (s == null) return ('Not submitted', StatusBadgeKind.warning);
    if (s.status == 'graded' || s.grade != null) return ('Graded • ${s.grade}/${assignment.totalMarks}', StatusBadgeKind.success);
    return ('Submitted', StatusBadgeKind.info);
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
