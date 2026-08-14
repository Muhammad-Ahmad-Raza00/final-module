import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/file_conversion_service.dart';
import '../../../core/student/models/course_content_models.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';

/// S7 — Learning Resources tab: list of `learningResources`
/// (PDF/PPT/DOCX/Notes) with a download/open button per item. Students
/// never edit/delete here.
///
/// Per product decision: regardless of the format the teacher originally
/// uploaded (ppt/docx/notes/pdf), the student always downloads a PDF —
/// non-PDF resources are converted via [FileConversionService] before the
/// file opens.
class LearningResourcesTab extends StatefulWidget {
  final String courseId;
  const LearningResourcesTab({super.key, required this.courseId});

  @override
  State<LearningResourcesTab> createState() => _LearningResourcesTabState();
}

class _LearningResourcesTabState extends State<LearningResourcesTab> {
  late Future<List<LearningResource>> _future;

  // Tracks which resource is currently being converted, so only that row
  // shows a loading state (not the whole list).
  String? _convertingResourceId;

  @override
  void initState() {
    super.initState();
    _future = context.read<FirestoreService>().getLearningResources(widget.courseId);
  }

  Future<void> _downloadAsPdf(LearningResource resource) async {
    setState(() => _convertingResourceId = resource.id);

    final conversion = context.read<FileConversionService>();
    String pdfUrl;
    try {
      pdfUrl = await conversion.convertToPdf(
        fileUrl: resource.fileUrl,
        sourceType: resource.type,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _convertingResourceId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not convert this file to PDF. Please try again.')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _convertingResourceId = null);

    final uri = Uri.tryParse(pdfUrl);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the PDF.')),
      );
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'ppt':
        return Icons.slideshow_outlined;
      case 'docx':
        return Icons.description_outlined;
      case 'notes':
        return Icons.sticky_note_2_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LearningResource>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final resources = snapshot.data!;
        if (resources.isEmpty) {
          return const EmptyState(
            icon: Icons.folder_open_outlined,
            message: 'No learning resources posted yet.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: resources.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final r = resources[index];
            final converting = _convertingResourceId == r.id;
            return Material(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(12)),
                      child: Icon(_iconFor(r.type), color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.title, style: Theme.of(context).textTheme.titleMedium),
                          Text(
                            r.type == 'pdf' ? 'PDF' : '${r.type.toUpperCase()} • downloads as PDF',
                            style: const TextStyle(fontSize: 11, color: Colors.black45),
                          ),
                        ],
                      ),
                    ),
                    if (converting)
                      const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        ),
                      )
                    else
                      IconButton(
                        tooltip: 'Download as PDF',
                        onPressed: () => _downloadAsPdf(r),
                        icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
