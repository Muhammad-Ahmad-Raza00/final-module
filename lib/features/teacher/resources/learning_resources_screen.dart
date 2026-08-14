import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/learning_resource_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/empty_state.dart';

class LearningResourcesScreen extends StatefulWidget {
  final String courseId;
  const LearningResourcesScreen({super.key, required this.courseId});

  @override
  State<LearningResourcesScreen> createState() => _LearningResourcesScreenState();
}

class _LearningResourcesScreenState extends State<LearningResourcesScreen> {
  late Future<List<LearningResourceModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<FirestoreService>().getResourcesForCourse(widget.courseId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  ResourceType _detectType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return ResourceType.pdf;
      case 'ppt':
      case 'pptx':
        return ResourceType.ppt;
      case 'doc':
      case 'docx':
        return ResourceType.docx;
      default:
        return ResourceType.notes;
    }
  }

  Future<void> _uploadResource() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'ppt', 'pptx', 'doc', 'docx'],
    );
    if (result == null || result.files.isEmpty || !mounted) return;
    final file = result.files.single;

    final titleController = TextEditingController(text: file.name.split('.').first);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name this resource'),
        content: TextField(
          controller: titleController,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Upload')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<FirestoreService>().uploadResource(LearningResourceModel(
          id: '',
          courseId: widget.courseId,
          title: titleController.text.trim().isEmpty ? file.name : titleController.text.trim(),
          type: _detectType(file.name),
          fileUrl: 'mock://resources/${file.name}',
          uploadedAt: DateTime.now(),
        ));
    _refresh();
  }

  Future<void> _rename(LearningResourceModel r) async {
    final controller = TextEditingController(text: r.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename resource'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Title')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newTitle != null && newTitle.isNotEmpty) {
      await context.read<FirestoreService>().renameResource(r.id, newTitle);
      _refresh();
    }
  }

  Future<void> _delete(LearningResourceModel r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete resource?'),
        content: Text('"${r.title}" will be removed.'),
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
      await context.read<FirestoreService>().deleteResource(r.id);
      _refresh();
    }
  }

  IconData _iconFor(ResourceType type) {
    switch (type) {
      case ResourceType.pdf:
        return Icons.picture_as_pdf_outlined;
      case ResourceType.ppt:
        return Icons.slideshow_outlined;
      case ResourceType.docx:
        return Icons.description_outlined;
      case ResourceType.notes:
        return Icons.sticky_note_2_outlined;
    }
  }

  String _labelFor(ResourceType type) {
    switch (type) {
      case ResourceType.pdf:
        return 'PDF';
      case ResourceType.ppt:
        return 'Presentation';
      case ResourceType.docx:
        return 'Document';
      case ResourceType.notes:
        return 'Notes';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Upload'),
        onPressed: _uploadResource,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<LearningResourceModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final resources = snapshot.data ?? [];
            if (resources.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.folder_outlined,
                    title: 'No resources yet',
                    subtitle: 'Upload PDFs, slides, or docs for students to study from.',
                  ),
                ],
              );
            }

            final grouped = <ResourceType, List<LearningResourceModel>>{};
            for (final r in resources) {
              grouped.putIfAbsent(r.type, () => []).add(r);
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                for (final type in grouped.keys) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 4),
                    child: Text(_labelFor(type),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.primary)),
                  ),
                  ...grouped[type]!.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.secondary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(_iconFor(r.type),
                                    size: 20, color: Theme.of(context).colorScheme.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                                    Text(DateFormat('MMM d, y').format(r.uploadedAt),
                                        style: const TextStyle(fontSize: 11, color: Colors.black45)),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(Icons.more_vert, size: 20),
                                onSelected: (v) {
                                  if (v == 'rename') _rename(r);
                                  if (v == 'delete') _delete(r);
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(value: 'rename', child: Text('Rename')),
                                  const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete', style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
