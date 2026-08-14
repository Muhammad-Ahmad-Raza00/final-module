enum ResourceType { pdf, ppt, docx, notes }

class LearningResourceModel {
  final String id;
  final String courseId;
  final String title;
  final ResourceType type;
  final String fileUrl;
  final DateTime uploadedAt;

  LearningResourceModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    required this.fileUrl,
    required this.uploadedAt,
  });
}
