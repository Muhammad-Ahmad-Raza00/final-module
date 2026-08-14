class NotificationModel {
  final String id;
  final String userId;
  final String courseId;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.type,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });
}
