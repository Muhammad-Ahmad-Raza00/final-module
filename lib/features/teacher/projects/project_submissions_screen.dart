import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/project_model.dart';
import '../../../core/teacher/models/project_submission_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/empty_state.dart';

class ProjectSubmissionsScreen extends StatefulWidget {
  final ProjectModel project;
  const ProjectSubmissionsScreen({super.key, required this.project});

  @override
  State<ProjectSubmissionsScreen> createState() => _ProjectSubmissionsScreenState();
}

class _ProjectSubmissionsScreenState extends State<ProjectSubmissionsScreen> {
  late Future<List<ProjectSubmissionModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<FirestoreService>().getSubmissionsForProject(widget.project.id);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  void _downloadZip(ProjectSubmissionModel s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Downloading ${s.zipFileUrl ?? "file"}…')),
    );
  }

  Future<void> _openGradeSheet(ProjectSubmissionModel s) async {
    if (!s.isSubmitted) return;
    final graded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProjectGradeSheet(submission: s),
    );
    if (graded == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.title)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<ProjectSubmissionModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final submissions = snapshot.data ?? [];
            final submittedCount = submissions.where((s) => s.isSubmitted).length;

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
                      child: _ProjectSubmissionCard(
                        submission: s,
                        onGrade: () => _openGradeSheet(s),
                        onDownload: () => _downloadZip(s),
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

class _ProjectSubmissionCard extends StatelessWidget {
  final ProjectSubmissionModel submission;
  final VoidCallback onGrade;
  final VoidCallback onDownload;

  const _ProjectSubmissionCard({
    required this.submission,
    required this.onGrade,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d, y • h:mm a');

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
              if (!submission.isSubmitted)
                const Text('Not submitted', style: TextStyle(color: Colors.black45, fontSize: 12)),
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
              ] else if (submission.isSubmitted) ...[
                const Text('Not graded yet', style: TextStyle(color: Colors.black45, fontSize: 13)),
                const Spacer(),
              ] else
                const Spacer(),
              if (submission.isSubmitted) ...[
                IconButton(
                  icon: const Icon(Icons.download_outlined),
                  tooltip: 'Download ZIP',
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

class _ProjectGradeSheet extends StatefulWidget {
  final ProjectSubmissionModel submission;
  const _ProjectGradeSheet({required this.submission});

  @override
  State<_ProjectGradeSheet> createState() => _ProjectGradeSheetState();
}

class _ProjectGradeSheetState extends State<_ProjectGradeSheet> {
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
    if (grade == null || grade < 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a valid grade.')));
      return;
    }
    setState(() => _saving = true);
    await context
        .read<FirestoreService>()
        .gradeProjectSubmission(widget.submission.id, grade, _feedbackController.text.trim());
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
              decoration: const InputDecoration(labelText: 'Grade'),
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
