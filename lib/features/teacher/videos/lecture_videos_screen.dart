import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/teacher/models/lecture_video_model.dart';
import '../../../core/teacher/services/firestore_service.dart';
import '../../../core/teacher/theme/app_theme.dart';
import '../../../core/teacher/widgets/empty_state.dart';

class LectureVideosScreen extends StatefulWidget {
  final String courseId;
  const LectureVideosScreen({super.key, required this.courseId});

  @override
  State<LectureVideosScreen> createState() => _LectureVideosScreenState();
}

class _LectureVideosScreenState extends State<LectureVideosScreen> {
  late Future<List<LectureVideoModel>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<FirestoreService>().getVideosForCourse(widget.courseId);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _openForm({LectureVideoModel? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _VideoFormSheet(courseId: widget.courseId, existing: existing),
    );
    if (saved == true) _refresh();
  }

  Future<void> _delete(LectureVideoModel v) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete video link?'),
        content: Text('"${v.title}" will be removed from this course.'),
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
      await context.read<FirestoreService>().deleteVideo(v.id);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add Video'),
        onPressed: () => _openForm(),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<LectureVideoModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final videos = snapshot.data ?? [];
            if (videos.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.play_circle_outline,
                    title: 'No lecture videos yet',
                    subtitle: 'Tap "Add Video" to link a YouTube or Drive video.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.play_arrow_rounded,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(videos[i].title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(videos[i].url,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.black54, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(DateFormat('MMM d, y').format(videos[i].addedAt),
                              style: const TextStyle(color: Colors.black38, fontSize: 11)),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (v) {
                        if (v == 'edit') _openForm(existing: videos[i]);
                        if (v == 'delete') _delete(videos[i]);
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VideoFormSheet extends StatefulWidget {
  final String courseId;
  final LectureVideoModel? existing;
  const _VideoFormSheet({required this.courseId, this.existing});

  @override
  State<_VideoFormSheet> createState() => _VideoFormSheetState();
}

class _VideoFormSheetState extends State<_VideoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  bool _saving = false;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existing?.title ?? '');
    _urlController = TextEditingController(text: widget.existing?.url ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  bool _looksLikeValidUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.isScheme('HTTP') || uri.isScheme('HTTPS')) &&
        uri.host.contains('.');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final service = context.read<FirestoreService>();

    try {
      if (isEditing) {
        await service.updateVideo(LectureVideoModel(
          id: widget.existing!.id,
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          url: _urlController.text.trim(),
          addedAt: widget.existing!.addedAt,
        ));
      } else {
        await service.addVideo(LectureVideoModel(
          id: '',
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          url: _urlController.text.trim(),
          addedAt: DateTime.now(),
        ));
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
        child: Form(
          key: _formKey,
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
              Text(isEditing ? 'Edit Video Link' : 'Add Video Link',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: 'YouTube or Drive URL',
                  hintText: 'https://youtube.com/watch?v=...',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (!_looksLikeValidUrl(v)) return 'Enter a valid https:// link';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isEditing ? 'Save Changes' : 'Add Video'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
