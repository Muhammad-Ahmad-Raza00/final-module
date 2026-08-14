import 'package:flutter/material.dart';
import '../../../core/teacher/theme/app_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/assignment_model.dart';
import '../../../core/teacher/services/firestore_service.dart';

class AssignmentFormScreen extends StatefulWidget {
  final String courseId;
  final AssignmentModel? assignment;

  const AssignmentFormScreen({super.key, required this.courseId, this.assignment});

  bool get isEditing => assignment != null;

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _instructionsController;
  late final TextEditingController _marksController;

  DateTime? _deadline;
  String? _fileName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.assignment;
    _titleController = TextEditingController(text: a?.title ?? '');
    _instructionsController = TextEditingController(text: a?.instructions ?? '');
    _marksController = TextEditingController(text: a?.totalMarks.toStringAsFixed(0) ?? '');
    _deadline = a?.deadline;
    _fileName = a?.fileUrl;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _instructionsController.dispose();
    _marksController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 7)),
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

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.isNotEmpty) {
      setState(() => _fileName = result.files.single.name);
    }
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
        await service.updateAssignment(widget.assignment!.copyWith(
          title: _titleController.text.trim(),
          instructions: _instructionsController.text.trim(),
          fileUrl: _fileName,
          deadline: _deadline,
          totalMarks: double.parse(_marksController.text.trim()),
        ));
      } else {
        // createAssignment also writes a `notifications` doc for every
        // enrolled student (type: assignment_created) per Shared Foundation.
        await service.createAssignment(AssignmentModel(
          id: '',
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          instructions: _instructionsController.text.trim(),
          fileUrl: _fileName,
          deadline: _deadline!,
          totalMarks: double.parse(_marksController.text.trim()),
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
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Assignment' : 'New Assignment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _instructionsController,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Instructions'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickFile,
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
                    Expanded(
                      child: Text(
                        _fileName ?? 'Attach assignment file (optional)',
                        style: TextStyle(color: _fileName == null ? Colors.black45 : Colors.black87),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
            const SizedBox(height: 16),
            TextFormField(
              controller: _marksController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total marks'),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (double.tryParse(v.trim()) == null) return 'Enter a valid number';
                return null;
              },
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
                  : Text(widget.isEditing ? 'Save Changes' : 'Post Assignment'),
            ),
          ],
        ),
      ),
    );
  }
}
