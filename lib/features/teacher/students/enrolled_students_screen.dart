import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/models/enrollment_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/empty_state.dart';

class EnrolledStudentsScreen extends StatefulWidget {
  final CourseModel course;
  const EnrolledStudentsScreen({super.key, required this.course});

  @override
  State<EnrolledStudentsScreen> createState() => _EnrolledStudentsScreenState();
}

class _EnrolledStudentsScreenState extends State<EnrolledStudentsScreen> {
  late Future<List<EnrolledStudent>> _studentsFuture;
  late Future<List<EnrolledStudent>> _pendingFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final service = context.read<FirestoreService>();
    _studentsFuture = service.getEnrolledStudents(widget.course.id);
    _pendingFuture = widget.course.requireApproval
        ? service.getPendingRequests(widget.course.id)
        : Future.value(const []);
  }

  Future<void> _refresh() async {
    setState(_load);
    await Future.wait([_studentsFuture, _pendingFuture]);
  }

  Future<void> _approve(EnrolledStudent s) async {
    await context.read<FirestoreService>().approveEnrollment(s.enrollmentId);
    _refresh();
  }

  Future<void> _reject(EnrolledStudent s) async {
    await context.read<FirestoreService>().rejectEnrollment(s.enrollmentId);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<List<EnrolledStudent>>>(
        future: Future.wait([_studentsFuture, _pendingFuture]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final students = snapshot.data?[0] ?? [];
          final pending = snapshot.data?[1] ?? [];

          if (students.isEmpty && pending.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 60),
                EmptyState(
                  icon: Icons.people_outline,
                  title: 'No students yet',
                  subtitle: 'Enrolled students will show up here once they join.',
                ),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.groups_rounded, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      '${students.length} enrolled student${students.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (pending.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Pending requests', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                ...pending.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PendingCard(
                        student: s,
                        onApprove: () => _approve(s),
                        onReject: () => _reject(s),
                      ),
                    )),
              ],
              if (students.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Enrolled', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                ...students.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _StudentCard(student: s),
                    )),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final EnrolledStudent student;
  const _StudentCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.secondary,
            child: Text(
              student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(student.email, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
          Text(
            'Since ${DateFormat('MMM d').format(student.enrolledAt)}',
            style: const TextStyle(fontSize: 11, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final EnrolledStudent student;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingCard({required this.student, required this.onApprove, required this.onReject});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.orange.withOpacity(0.2),
            child: Text(
              student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.orange),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(student.email, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.red),
            tooltip: 'Reject',
            onPressed: onReject,
          ),
          IconButton(
            icon: const Icon(Icons.check_rounded, color: Colors.green),
            tooltip: 'Approve',
            onPressed: onApprove,
          ),
        ],
      ),
    );
  }
}
