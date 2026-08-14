class ProjectModel {
  final String id;
  final String courseId;
  final String title;
  final String? requirementsFileUrl;
  final List<String> supportingFiles;
  final DateTime deadline;
  final DateTime createdAt;

  ProjectModel({
    required this.id,
    required this.courseId,
    required this.title,
    this.requirementsFileUrl,
    this.supportingFiles = const [],
    required this.deadline,
    required this.createdAt,
  });
}
