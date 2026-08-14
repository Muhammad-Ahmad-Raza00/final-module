import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/project_model.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';

/// S6 — Project detail: download requirements + supporting files, upload a
/// ZIP-only submission (validated client-side), and show grade/feedback
/// once graded.
class ProjectDetailScreen extends StatefulWidget {
  final String projectId;
  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  Project? _project;
  ProjectSubmission? _submission;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final found = await _findProject(firestore);
    final submission =
        found == null ? null : await firestore.getProjectSubmission(found.id, auth.uid!);
    if (!mounted) return;
    setState(() {
      _project = found;
      _submission = submission;
      _loading = false;
    });
  }

  // Same rationale as AssignmentDetailScreen: FirestoreService's interface
  // is collection-scoped (getProjects takes a courseId). We resolve the
  // single project by its id by scanning courses in this demo dataset; a
  // real implementation would do a direct doc-id fetch.
  Future<Project?> _findProject(FirestoreService firestore) async {
    final courses = await firestore.getCourses();
    for (final c in courses) {
      final projects = await firestore.getProjects(c.id);
      for (final p in projects) {
        if (p.id == widget.projectId) return p;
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
      allowedExtensions: ['zip'],
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final ext = (file.extension ?? '').toLowerCase();
    if (ext != 'zip') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only ZIP files are accepted for project submissions.')),
      );
      return;
    }

    setState(() => _submitting = true);

    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    final fakeZipUrl = 'local://${file.name}';

    final submission = await firestore.submitProject(
      projectId: widget.projectId,
      studentId: auth.uid!,
      zipFileUrl: fakeZipUrl,
    );

    if (!mounted) return;
    setState(() {
      _submission = submission;
      _submitting = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project Submitted Successfully'), backgroundColor: Color(0xFF15803D)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: CenteredLoader());
    final project = _project;
    if (project == null) {
      return const Scaffold(body: EmptyState(icon: Icons.error_outline, message: 'Project not found.'));
    }

    final deadlinePassed = DateTime.now().isAfter(project.deadline);

    return Scaffold(
      appBar: AppBar(title: Text(project.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: deadlinePassed ? const Color(0xFFFEF2F2) : AppColors.secondary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_outlined, color: deadlinePassed ? Colors.red : AppColors.primary),
                  const SizedBox(width: 10),
                  Text(
                    deadlinePassed
                        ? 'Deadline passed (${_formatDate(project.deadline)})'
                        : 'Due ${_formatDate(project.deadline)}',
                    style: TextStyle(
                      color: deadlinePassed ? Colors.red : AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Requirements', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (project.requirementsFileUrl != null)
              OutlinedButton.icon(
                onPressed: () => _openFile(project.requirementsFileUrl),
                icon: const Icon(Icons.description_outlined),
                label: const Text('Download requirements'),
              ),
            if (project.supportingFiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Supporting files', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              ...project.supportingFiles.map(
                (f) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: () => _openFile(f),
                    icon: const Icon(Icons.attach_file),
                    label: Text(f.split('/').last),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Text('Your submission', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _ProjectSubmissionCard(submission: _submission),
            const SizedBox(height: 20),
            if (!deadlinePassed)
              ElevatedButton.icon(
                onPressed: _submitting ? null : _pickAndSubmit,
                icon: _submitting
                    ? const SizedBox(
                        height: 16, width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.upload_file_outlined),
                label: Text(_submission == null ? 'Upload Project (.zip)' : 'Replace Submission'),
              )
            else
              const Text('The deadline has passed — submissions are closed.', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _ProjectSubmissionCard extends StatelessWidget {
  final ProjectSubmission? submission;
  const _ProjectSubmissionCard({required this.submission});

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
            label: graded ? 'Graded • ${s.grade}' : 'Submitted',
            kind: graded ? StatusBadgeKind.success : StatusBadgeKind.info,
          ),
          const SizedBox(height: 8),
          Text('File: ${s.zipFileUrl.split('/').last}', style: const TextStyle(fontSize: 13)),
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
