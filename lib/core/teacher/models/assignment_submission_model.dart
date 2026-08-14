enum SubmissionStatus { onTime, late, notSubmitted }

class AssignmentSubmissionModel {
  final String id;
  final String assignmentId;
  final String studentId;
  final String studentName;
  final String? fileUrl;
  final DateTime? submittedAt;
  final SubmissionStatus status;
  final double? grade;
  final String? feedback;

  AssignmentSubmissionModel({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    required this.studentName,
    this.fileUrl,
    this.submittedAt,
    this.status = SubmissionStatus.notSubmitted,
    this.grade,
    this.feedback,
  });

  bool get isGraded => grade != null;

  AssignmentSubmissionModel copyWith({
    double? grade,
    String? feedback,
  }) {
    return AssignmentSubmissionModel(
      id: id,
      assignmentId: assignmentId,
      studentId: studentId,
      studentName: studentName,
      fileUrl: fileUrl,
      submittedAt: submittedAt,
      status: status,
      grade: grade ?? this.grade,
      feedback: feedback ?? this.feedback,
    );
  }
}
