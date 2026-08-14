import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/project_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';

class ProjectFormScreen extends StatefulWidget {
  final String courseId;
  final ProjectModel? project;

  const ProjectFormScreen({super.key, required this.courseId, this.project});

  bool get isEditing => project != null;

  @override
  State<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends State<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;

  String? _requirementsFileName;
  List<String> _supportingFiles = [];
  DateTime? _deadline;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _titleController = TextEditingController(text: p?.title ?? '');
    _requirementsFileName = p?.requirementsFileUrl;
    _supportingFiles = List.of(p?.supportingFiles ?? []);
    _deadline = p?.deadline;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickRequirementsFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.isNotEmpty) {
      setState(() => _requirementsFileName = result.files.single.name);
    }
  }

  Future<void> _pickSupportingFiles() async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result != null && result.files.isNotEmpty) {
      setState(() => _supportingFiles.addAll(result.files.map((f) => f.name)));
    }
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline ?? DateTime.now()),
    );
    if (time == null) return;
    setState(() {
      _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deadline == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please pick a deadline.')));
      return;
    }
    setState(() => _saving = true);
    final service = context.read<FirestoreService>();

    try {
      if (widget.isEditing) {
        await service.updateProject(ProjectModel(
          id: widget.project!.id,
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          requirementsFileUrl: _requirementsFileName,
          supportingFiles: _supportingFiles,
          deadline: _deadline!,
          createdAt: widget.project!.createdAt,
        ));
      } else {
        // createProject also writes a `notifications` doc for every
        // enrolled student, same pattern as T4 assignments.
        await service.createProject(ProjectModel(
          id: '',
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          requirementsFileUrl: _requirementsFileName,
          supportingFiles: _supportingFiles,
          deadline: _deadline!,
          createdAt: DateTime.now(),
        ));
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Project' : 'New Project')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Project title'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickRequirementsFile,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.description_outlined, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _requirementsFileName ?? 'Upload requirements file',
                        style: TextStyle(
                            color: _requirementsFileName == null ? Colors.black45 : Colors.black87),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickSupportingFiles,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.attach_file_rounded, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      _supportingFiles.isEmpty
                          ? 'Add supporting files (optional)'
                          : '${_supportingFiles.length} supporting file(s) added',
                      style: TextStyle(
                          color: _supportingFiles.isEmpty ? Colors.black45 : Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
            if (_supportingFiles.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _supportingFiles
                    .map((f) => Chip(
                          label: Text(f, overflow: TextOverflow.ellipsis),
                          onDeleted: () => setState(() => _supportingFiles.remove(f)),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickDeadline,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_outlined, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      _deadline == null
                          ? 'Pick deadline (date & time)'
                          : _deadline.toString().substring(0, 16),
                      style: TextStyle(color: _deadline == null ? Colors.black45 : Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Post Project'),
            ),
          ],
        ),
      ),
    );
  }
}
