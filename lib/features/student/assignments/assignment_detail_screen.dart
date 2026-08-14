import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/assignment_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';

/// S5 — Assignment detail: instructions, file download, deadline
/// countdown, upload (PDF/DOCX/ZIP), replace-before-deadline, and
/// submission/grade status.
class AssignmentDetailScreen extends StatefulWidget {
  final String assignmentId;
  const AssignmentDetailScreen({super.key, required this.assignmentId});

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen> {
  Assignment? _assignment;
  AssignmentSubmission? _submission;
  bool _loading = true;
  bool _submitting = false;
  Timer? _countdownTimer;

  static const _allowedExtensions = ['pdf', 'docx', 'zip'];

  @override
  void initState() {
    super.initState();
    _load();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final found = await _findAssignment(firestore);
    final submission = found == null
        ? null
        : await firestore.getAssignmentSubmission(found.id, auth.uid!);
    if (!mounted) return;
    setState(() {
      _assignment = found;
      _submission = submission;
      _loading = false;
    });
  }

  // FirestoreService's interface is collection-scoped (getAssignments takes
  // a courseId), matching how a real Firestore query would work. Since this
  // screen only receives an assignmentId (from the S5 list), and courses
  // are few in this fake/demo dataset, we resolve it by checking every
  // published course's assignments. A real implementation would instead do
  // a direct doc-id fetch (`assignments/{id}`).
  Future<Assignment?> _findAssignment(FirestoreService firestore) async {
    final courses = await firestore.getCourses();
    for (final c in courses) {
      final assignments = await firestore.getAssignments(c.id);
      for (final a in assignments) {
        if (a.id == widget.assignmentId) return a;
      }
    }
    return null;
  }

  Future<void> _openFile(String? url) async {
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open file link.')),
      );
    }
  }

  Future<void> _pickAndSubmit() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExtensions,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final ext = (file.extension ?? '').toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only PDF, DOCX, or ZIP files are accepted.')),
      );
      return;
    }

    setState(() => _submitting = true);

    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    // Storage upload is deferred — we record the picked file's name/path as
    // a stand-in fileUrl so the submission flow is fully exercised end to
    // end. Swap in a real upload (Firebase Storage, etc.) later.
    final fakeFileUrl = 'local://${file.name}';

    final submission = await firestore.submitAssignment(
      assignmentId: widget.assignmentId,
      studentId: auth.uid!,
      fileUrl: fakeFileUrl,
    );

    if (!mounted) return;
    setState(() {
      _submission = submission;
      _submitting = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Submitted Successfully'), backgroundColor: Color(0xFF15803D)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: CenteredLoader());
    final assignment = _assignment;
    if (assignment == null) {
      return const Scaffold(body: EmptyState(icon: Icons.error_outline, message: 'Assignment not found.'));
    }

    final deadlinePassed = DateTime.now().isAfter(assignment.deadline);
    final canSubmit = !deadlinePassed;

    return Scaffold(
      appBar: AppBar(title: Text(assignment.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CountdownBanner(deadline: assignment.deadline),
            const SizedBox(height: 20),
            Text('Instructions', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(assignment.instructions, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
            Text('Total marks: ${assignment.totalMarks}', style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 20),
            if (assignment.fileUrl != null)
              OutlinedButton.icon(
                onPressed: () => _openFile(assignment.fileUrl),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Download assignment file'),
              ),
            const SizedBox(height: 28),
            Text('Your submission', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _SubmissionStatusCard(submission: _submission, totalMarks: assignment.totalMarks),
            const SizedBox(height: 20),
            if (canSubmit)
              ElevatedButton.icon(
                onPressed: _submitting ? null : _pickAndSubmit,
                icon: _submitting
                    ? const SizedBox(
                        height: 16, width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.upload_outlined),
                label: Text(_submission == null ? 'Upload Submission' : 'Replace Submission'),
              )
            else
              const Text(
                'The deadline has passed — submissions are closed.',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBanner extends StatelessWidget {
  final DateTime deadline;
  const _CountdownBanner({required this.deadline});

  @override
  Widget build(BuildContext context) {
    final remaining = deadline.difference(DateTime.now());
    final overdue = remaining.isNegative;

    String text;
    if (overdue) {
      text = 'Deadline passed';
    } else {
      final d = remaining.inDays;
      final h = remaining.inHours % 24;
      final m = remaining.inMinutes % 60;
      final s = remaining.inSeconds % 60;
      text = d > 0 ? '${d}d ${h}h ${m}m left' : '${h}h ${m}m ${s}s left';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: overdue ? const Color(0xFFFEF2F2) : AppColors.secondary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: overdue ? Colors.red : AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: overdue ? Colors.red : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionStatusCard extends StatelessWidget {
  final AssignmentSubmission? submission;
  final int totalMarks;

  const _SubmissionStatusCard({required this.submission, required this.totalMarks});

  @override
  Widget build(BuildContext context) {
    final s = submission;
    if (s == null) {
      return const StatusBadge(label: 'Not submitted', kind: StatusBadgeKind.warning);
    }

    final graded = s.grade != null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(
            label: graded ? 'Graded • ${s.grade}/$totalMarks' : 'Submitted',
            kind: graded ? StatusBadgeKind.success : StatusBadgeKind.info,
          ),
          const SizedBox(height: 8),
          Text('File: ${s.fileUrl.split('/').last}', style: const TextStyle(fontSize: 13)),
          Text(
            'Submitted at ${s.submittedAt.day}/${s.submittedAt.month}/${s.submittedAt.year}',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          if (graded && s.feedback != null) ...[
            const SizedBox(height: 10),
            Text('Feedback', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(s.feedback!, style: const TextStyle(fontSize: 13)),
          ],
        ],
      ),
    );
  }
}
