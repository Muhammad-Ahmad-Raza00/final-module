import 'package:flutter/material.dart';
import '../../../core/teacher/theme/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/assignment_model.dart';
import '../../../core/teacher/models/assignment_submission_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/widgets/empty_state.dart';
import '../../../core/teacher/widgets/status_badge.dart';

class AssignmentSubmissionsScreen extends StatefulWidget {
  final AssignmentModel assignment;
  const AssignmentSubmissionsScreen({super.key, required this.assignment});

  @override
  State<AssignmentSubmissionsScreen> createState() => _AssignmentSubmissionsScreenState();
}

class _AssignmentSubmissionsScreenState extends State<AssignmentSubmissionsScreen> {
  late Future<List<AssignmentSubmissionModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context
        .read<FirestoreService>()
        .getSubmissionsForAssignment(widget.assignment.id);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _openGradeSheet(AssignmentSubmissionModel submission) async {
    if (submission.status == SubmissionStatus.notSubmitted) return;

    final graded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GradeSheet(
        submission: submission,
        totalMarks: widget.assignment.totalMarks,
      ),
    );
    if (graded == true) _refresh();
  }

  void _downloadFile(AssignmentSubmissionModel s) {
    // Real download wired once Firebase Storage is connected — mock for now.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Downloading ${s.fileUrl ?? "file"}…')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.assignment.title)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<AssignmentSubmissionModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final submissions = snapshot.data ?? [];
            final submittedCount =
                submissions.where((s) => s.status != SubmissionStatus.notSubmitted).length;

            if (submissions.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No students enrolled',
                    subtitle: 'Submissions will appear here once students are enrolled.',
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
                      Icon(Icons.fact_check_outlined, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 10),
                      Text(
                        '$submittedCount of ${submissions.length} students submitted',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...submissions.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SubmissionCard(
                        submission: s,
                        onGrade: () => _openGradeSheet(s),
                        onDownload: () => _downloadFile(s),
                      ),
                    )),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final AssignmentSubmissionModel submission;
  final VoidCallback onGrade;
  final VoidCallback onDownload;

  const _SubmissionCard({
    required this.submission,
    required this.onGrade,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final notSubmitted = submission.status == SubmissionStatus.notSubmitted;
    final dateFmt = DateFormat('MMM d, y • h:mm a');

    Color statusColor;
    String statusLabel;
    switch (submission.status) {
      case SubmissionStatus.onTime:
        statusColor = Colors.green;
        statusLabel = 'On time';
        break;
      case SubmissionStatus.late:
        statusColor = Colors.red;
        statusLabel = 'Late';
        break;
      case SubmissionStatus.notSubmitted:
        statusColor = Colors.grey;
        statusLabel = 'Not submitted';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                child: Text(
                  submission.studentName.isNotEmpty
                      ? submission.studentName[0].toUpperCase()
                      : '?',
                  style: TextStyle(color: Theme.of(context).colorScheme.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(submission.studentName, style: Theme.of(context).textTheme.titleMedium),
                    if (submission.submittedAt != null)
                      Text(dateFmt.format(submission.submittedAt!),
                          style: const TextStyle(fontSize: 12, color: Colors.black45)),
                  ],
                ),
              ),
              StatusBadge(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (submission.isGraded) ...[
                const Icon(Icons.grade_rounded, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text('Graded: ${submission.grade!.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const Spacer(),
              ] else if (!notSubmitted) ...[
                const Text('Not graded yet',
                    style: TextStyle(color: Colors.black45, fontSize: 13)),
                const Spacer(),
              ] else
                const Spacer(),
              if (!notSubmitted) ...[
                IconButton(
                  icon: const Icon(Icons.download_outlined),
                  tooltip: 'Download file',
                  onPressed: onDownload,
                ),
                FilledButton.tonal(
                  onPressed: onGrade,
                  child: Text(submission.isGraded ? 'Edit Grade' : 'Grade'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GradeSheet extends StatefulWidget {
  final AssignmentSubmissionModel submission;
  final double totalMarks;
  const _GradeSheet({required this.submission, required this.totalMarks});

  @override
  State<_GradeSheet> createState() => _GradeSheetState();
}

class _GradeSheetState extends State<_GradeSheet> {
  late final TextEditingController _gradeController;
  late final TextEditingController _feedbackController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _gradeController =
        TextEditingController(text: widget.submission.grade?.toStringAsFixed(0) ?? '');
    _feedbackController = TextEditingController(text: widget.submission.feedback ?? '');
  }

  @override
  void dispose() {
    _gradeController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final grade = double.tryParse(_gradeController.text.trim());
    if (grade == null || grade < 0 || grade > widget.totalMarks) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter a grade between 0 and ${widget.totalMarks.toStringAsFixed(0)}')),
      );
      return;
    }
    setState(() => _saving = true);
    await context.read<FirestoreService>().gradeSubmission(
          widget.submission.id,
          grade,
          _feedbackController.text.trim(),
        );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Grade ${widget.submission.studentName}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextField(
              controller: _gradeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Grade (out of ${widget.totalMarks.toStringAsFixed(0)})',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Feedback'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Grade'),
            ),
          ],
        ),
      ),
    );
  }
}
