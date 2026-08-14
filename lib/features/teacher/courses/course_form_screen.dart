import 'package:flutter/material.dart';
import '../../../core/teacher/theme/app_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/course_model.dart';
import '../../../core/teacher/services/auth_service.dart';
import '../../../core/teacher/services/firestore_service.dart';

class CourseFormScreen extends StatefulWidget {
  final CourseModel? course;
  const CourseFormScreen({super.key, this.course});

  bool get isEditing => course != null;

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _descController;
  late final TextEditingController _prereqController;

  late List<String> _prerequisites;
  late CourseDifficulty _difficulty;
  late bool _requireApproval;
  String? _thumbnailName; // mock URL — real upload wired once Storage is connected
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    _nameController = TextEditingController(text: c?.name ?? '');
    _categoryController = TextEditingController(text: c?.category ?? '');
    _descController = TextEditingController(text: c?.description ?? '');
    _prereqController = TextEditingController();
    _prerequisites = List.of(c?.prerequisites ?? []);
    _difficulty = c?.difficulty ?? CourseDifficulty.beginner;
    _requireApproval = c?.requireApproval ?? false;
    _thumbnailName = c?.thumbnailUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descController.dispose();
    _prereqController.dispose();
    super.dispose();
  }

  void _addPrerequisite() {
    final value = _prereqController.text.trim();
    if (value.isEmpty) return;
    setState(() {
      _prerequisites.add(value);
      _prereqController.clear();
    });
  }

  Future<void> _pickThumbnail() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.isNotEmpty) {
      setState(() => _thumbnailName = result.files.single.name);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final service = context.read<FirestoreService>();
    final teacherId = context.read<AuthService>().currentUser!.uid;

    try {
      if (widget.isEditing) {
        await service.updateCourse(widget.course!.copyWith(
          name: _nameController.text.trim(),
          category: _categoryController.text.trim(),
          description: _descController.text.trim(),
          thumbnailUrl: _thumbnailName,
          prerequisites: _prerequisites,
          difficulty: _difficulty,
          requireApproval: _requireApproval,
        ));
      } else {
        await service.createCourse(CourseModel(
          id: '',
          teacherId: teacherId,
          name: _nameController.text.trim(),
          category: _categoryController.text.trim(),
          description: _descController.text.trim(),
          thumbnailUrl: _thumbnailName,
          prerequisites: _prerequisites,
          difficulty: _difficulty,
          requireApproval: _requireApproval,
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
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Course' : 'New Course')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            GestureDetector(
              onTap: _pickThumbnail,
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.secondary,
                    style: BorderStyle.solid,
                  ),
                ),
                child: _thumbnailName == null
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 32, color: Colors.black45),
                            SizedBox(height: 6),
                            Text('Add thumbnail', style: TextStyle(color: Colors.black45)),
                          ],
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.image_rounded, size: 32),
                            const SizedBox(height: 6),
                            Text(_thumbnailName!, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Course name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(labelText: 'Category'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<CourseDifficulty>(
              value: _difficulty,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: CourseDifficulty.values
                  .map((d) => DropdownMenuItem(value: d, child: Text(d.label)))
                  .toList(),
              onChanged: (v) => setState(() => _difficulty = v!),
            ),
            const SizedBox(height: 16),
            Text('Prerequisites', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prereqController,
                    decoration: const InputDecoration(hintText: 'e.g. Intro to Programming'),
                    onFieldSubmitted: (_) => _addPrerequisite(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _addPrerequisite, icon: const Icon(Icons.add)),
              ],
            ),
            if (_prerequisites.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _prerequisites
                    .map((p) => Chip(
                          label: Text(p),
                          onDeleted: () => setState(() => _prerequisites.remove(p)),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                value: _requireApproval,
                onChanged: (v) => setState(() => _requireApproval = v),
                title: const Text('Require approval'),
                subtitle: const Text('Manually approve each enrollment request', style: TextStyle(fontSize: 12)),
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
                  : Text(widget.isEditing ? 'Save Changes' : 'Create Course'),
            ),
          ],
        ),
      ),
    );
  }
}
