import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/student/services/firestore_service.dart';
import '../../../core/student/services/auth_service.dart';
import '../../../core/student/models/course_content_models.dart';
import '../../../core/student/theme/app_theme.dart';
import '../../../core/student/widgets/shared_widgets.dart';
import '../course/course_home_screen.dart';

/// S9 — List `notifications` docs for the current student, newest first,
/// unread ones visually distinct. Tapping marks isRead: true and, if
/// relevant, deep-links to the related course. Notification *generation*
/// on real events (grading, new announcements, etc.) is out of scope here
/// — the Teacher-track session writes those docs; this screen only
/// implements read/list/mark-as-read.
class NotificationsScreen extends StatefulWidget {
  final bool embedded;
  const NotificationsScreen({super.key, required this.embedded});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<AppNotification>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AppNotification>> _load() {
    final firestore = context.read<FirestoreService>();
    final auth = context.read<AuthService>();
    return firestore.getNotifications(auth.uid!);
  }

  Future<void> _handleTap(AppNotification notification) async {
    final firestore = context.read<FirestoreService>();
    await firestore.markNotificationRead(notification.id);
    if (!mounted) return;
    setState(() => _future = _load());

    if (notification.courseId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CourseHomeScreen(courseId: notification.courseId!)),
      );
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'grade':
        return Icons.grade_outlined;
      case 'assignment':
        return Icons.assignment_outlined;
      case 'announcement':
        return Icons.campaign_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<AppNotification>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CenteredLoader();
        final notifications = snapshot.data!;
        if (notifications.isEmpty) {
          return const EmptyState(
            icon: Icons.notifications_none_outlined,
            message: 'You\'re all caught up — no notifications yet.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => setState(() => _future = _load()),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final n = notifications[index];
              return Material(
                color: n.isRead ? AppColors.surfaceVariant : AppColors.secondary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _handleTap(n),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_iconFor(n.type), color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.message,
                                style: TextStyle(
                                  fontWeight: n.isRead ? FontWeight.normal : FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(n.createdAt),
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (widget.embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('Notifications')), body: body);
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
