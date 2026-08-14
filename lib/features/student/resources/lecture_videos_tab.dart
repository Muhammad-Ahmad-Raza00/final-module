import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/models/course_content_models.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';

/// S7 — Lecture Videos tab: list of `lectureVideos` for the course. Tapping
/// opens the link externally. Students never upload here.
class LectureVideosTab extends StatefulWidget {
  final String courseId;
  const LectureVideosTab({super.key, required this.courseId});

  @override
  State<LectureVideosTab> createState() => _LectureVideosTabState();
}

class _LectureVideosTabState extends State<LectureVideosTab> {
  late Future<List<LectureVideo>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<FirestoreService>().getLectureVideos(widget.courseId);
  }

  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open video link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LectureVideo>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final videos = snapshot.data!;
        if (videos.isEmpty) {
          return const EmptyState(
            icon: Icons.play_circle_outline,
            message: 'No lecture videos posted yet.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: videos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final v = videos[index];
            return Material(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openVideo(v.url),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.play_arrow_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Text(v.title, style: Theme.of(context).textTheme.titleMedium)),
                      const Icon(Icons.open_in_new, size: 18, color: Colors.black38),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
