class ProjectSubmissionModel {
  final String id;
  final String projectId;
  final String studentId;
  final String studentName;
  final String? zipFileUrl;
  final DateTime? submittedAt;
  final double? grade;
  final String? feedback;

  ProjectSubmissionModel({
    required this.id,
    required this.projectId,
    required this.studentId,
    required this.studentName,
    this.zipFileUrl,
    this.submittedAt,
    this.grade,
    this.feedback,
  });

  bool get isSubmitted => zipFileUrl != null && submittedAt != null;
  bool get isGraded => grade != null;

  ProjectSubmissionModel copyWith({double? grade, String? feedback}) {
    return ProjectSubmissionModel(
      id: id,
      projectId: projectId,
      studentId: studentId,
      studentName: studentName,
      zipFileUrl: zipFileUrl,
      submittedAt: submittedAt,
      grade: grade ?? this.grade,
      feedback: feedback ?? this.feedback,
    );
  }
}
